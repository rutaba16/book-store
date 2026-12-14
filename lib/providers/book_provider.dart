import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../data/sample_books.dart';
import '../models/book.dart';
import '../models/parse.dart';
import '../services/db.dart';

enum SortOption { popular, newest, priceLow, priceHigh, rating }

extension SortOptionLabel on SortOption {
  String get label {
    switch (this) {
      case SortOption.popular:
        return 'Most popular';
      case SortOption.newest:
        return 'Newest release';
      case SortOption.priceLow:
        return 'Price: low to high';
      case SortOption.priceHigh:
        return 'Price: high to low';
      case SortOption.rating:
        return 'Top rated';
    }
  }
}

enum PriceFilter { all, under1500, mid1500To2500, above2500 }

extension PriceFilterLabel on PriceFilter {
  String get label {
    switch (this) {
      case PriceFilter.all:
        return 'All prices';
      case PriceFilter.under1500:
        return 'Under Rs. 1,500';
      case PriceFilter.mid1500To2500:
        return 'Rs. 1,500 – 2,500';
      case PriceFilter.above2500:
        return 'Above Rs. 2,500';
    }
  }

  bool matches(double price) {
    switch (this) {
      case PriceFilter.all:
        return true;
      case PriceFilter.under1500:
        return price < 1500;
      case PriceFilter.mid1500To2500:
        return price >= 1500 && price <= 2500;
      case PriceFilter.above2500:
        return price > 2500;
    }
  }
}

/// Loads the whole catalog ONCE with a live listener and keeps it in memory.
/// When Firestore has fewer than 5 books (e.g. fresh/unseeded database),
/// the built-in 30-book catalog is automatically included so the storefront
/// always displays rich book cards immediately.
class BookProvider extends ChangeNotifier {
  List<Book> _firestoreBooks = [];
  bool _loading = false;
  String? _error;
  bool _offline = false;
  bool _disposed = false;

  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _sub;
  Timer? _offlineTimer;

  BookProvider() {
    _listen();
  }

  /// Active catalog: Firestore books merged with built-in catalog books
  /// whenever Firestore hasn't been seeded yet.
  List<Book> get books {
    if (_firestoreBooks.length >= 5) return _firestoreBooks;
    final ids = _firestoreBooks.map((b) => b.id).toSet();
    final extras = _sampleCatalog.where((b) => !ids.contains(b.id));
    return [..._firestoreBooks, ...extras];
  }

  bool get hasSeededCatalog => _firestoreBooks.length >= 5;
  bool get loading => _loading;
  String? get error => _error;
  bool get isOffline => _offline;

  static final List<Book> _sampleCatalog = sampleBooks.map((b) {
    return Book(
      id: b['id'] as String,
      title: toText(b['title']),
      author: toText(b['author']),
      genre: toText(b['genre']),
      description: toText(b['description']),
      coverUrl: toText(b['coverUrl']),
      language: 'English',
      price: toDouble(b['price']),
      rating: toDouble(b['rating']),
      ratingCount: toInt(b['ratingCount']),
      soldCount: toInt(b['soldCount']),
      stock: toInt(b['stock']),
      pages: toInt(b['pages']),
      isBestseller: toBool(b['isBestseller']),
      releaseDate: b['releaseDate'] as DateTime,
      createdAt: b['releaseDate'] as DateTime,
    );
  }).toList();

  void _listen() {
    _sub?.cancel();
    _error = null;
    _loading = false;

    _sub = Db.books
        .snapshots(includeMetadataChanges: true)
        .listen(
          (snap) {
            _firestoreBooks = snap.docs.map(Book.fromDoc).toList();
            _loading = false;
            _error = null;
            _setOffline(snap.metadata.isFromCache);
            _notify();
          },
          onError: (Object e) {
            debugPrint('Books listen error: $e');
            _loading = false;
            // Even if Firestore fails, keep the built-in catalog usable.
            _error = _firestoreBooks.isEmpty
                ? null
                : 'We could not refresh books. Pull down to try again.';
            _notify();
          },
        );
  }

  /// Data from cache for more than 3 seconds = we are probably offline.
  /// (A short wait avoids the banner flashing when the app starts.)
  void _setOffline(bool fromCache) {
    _offlineTimer?.cancel();
    if (!fromCache) {
      if (_offline) {
        _offline = false;
        _notify();
      }
      return;
    }
    _offlineTimer = Timer(const Duration(seconds: 3), () {
      _offline = true;
      _notify();
    });
  }

  Future<void> refresh() async {
    _listen();
    _notify();
    await Future<void>.delayed(const Duration(milliseconds: 700));
  }

  // ---------------------- Ready-made lists for the UI -----------------------

  Book? byId(String id) {
    for (final b in books) {
      if (b.id == id) return b;
    }
    return null;
  }

  List<Book> get bestsellers {
    final all = books;
    var list = all.where((b) => b.isBestseller).toList();
    if (list.isEmpty) list = [...all];
    list.sort((a, b) => b.soldCount.compareTo(a.soldCount));
    return list.take(10).toList();
  }

  List<Book> get newArrivals {
    final list = [...books]
      ..sort((a, b) => b.releaseDate.compareTo(a.releaseDate));
    return list.take(10).toList();
  }

  List<Book> get topRated {
    final list = [...books]
      ..sort((a, b) {
        final byRating = b.rating.compareTo(a.rating);
        if (byRating != 0) return byRating;
        final byReviews = b.ratingCount.compareTo(a.ratingCount);
        return byReviews != 0 ? byReviews : b.soldCount.compareTo(a.soldCount);
      });
    return list.take(10).toList();
  }

  List<Book> get popular {
    return [...books]..sort((a, b) => b.soldCount.compareTo(a.soldCount));
  }

  List<String> get genres {
    final set = books.map((b) => b.genre).where((g) => g.isNotEmpty).toSet();
    return set.toList()..sort();
  }

  Map<String, int> get genreCounts {
    final counts = <String, int>{};
    for (final b in books) {
      if (b.genre.isEmpty) continue;
      counts[b.genre] = (counts[b.genre] ?? 0) + 1;
    }
    return counts;
  }

  /// Author name -> number of books, most books first.
  List<MapEntry<String, int>> get authors {
    final counts = <String, int>{};
    for (final b in books) {
      if (b.author.isEmpty) continue;
      counts[b.author] = (counts[b.author] ?? 0) + 1;
    }
    final list = counts.entries.toList()
      ..sort((a, b) {
        final byCount = b.value.compareTo(a.value);
        return byCount != 0 ? byCount : a.key.compareTo(b.key);
      });
    return list;
  }

  List<Book> byGenre(String genre) => _sorted(
    books.where((b) => b.genre == genre).toList(),
    SortOption.popular,
  );

  List<Book> byAuthor(String author) => _sorted(
    books.where((b) => b.author == author).toList(),
    SortOption.newest,
  );

  List<Book> related(Book book) {
    return books
        .where(
          (b) =>
              b.id != book.id &&
              (b.genre == book.genre || b.author == book.author),
        )
        .take(10)
        .toList();
  }

  /// Search by title, author or genre, then filter and sort.
  List<Book> search({
    String query = '',
    String? genre,
    SortOption sort = SortOption.popular,
    PriceFilter priceFilter = PriceFilter.all,
    bool inStockOnly = false,
  }) {
    final q = query.trim().toLowerCase();
    final result = books.where((b) {
      if (genre != null && b.genre != genre) return false;
      if (inStockOnly && !b.inStock) return false;
      if (!priceFilter.matches(b.price)) return false;
      if (q.isEmpty) return true;
      return b.title.toLowerCase().contains(q) ||
          b.author.toLowerCase().contains(q) ||
          b.genre.toLowerCase().contains(q);
    }).toList();
    return _sorted(result, sort);
  }

  List<Book> _sorted(List<Book> list, SortOption sort) {
    switch (sort) {
      case SortOption.popular:
        list.sort((a, b) => b.soldCount.compareTo(a.soldCount));
        break;
      case SortOption.newest:
        list.sort((a, b) => b.releaseDate.compareTo(a.releaseDate));
        break;
      case SortOption.priceLow:
        list.sort((a, b) => a.price.compareTo(b.price));
        break;
      case SortOption.priceHigh:
        list.sort((a, b) => b.price.compareTo(a.price));
        break;
      case SortOption.rating:
        list.sort((a, b) {
          final byRating = b.rating.compareTo(a.rating);
          return byRating != 0
              ? byRating
              : b.ratingCount.compareTo(a.ratingCount);
        });
        break;
    }
    return list;
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _sub?.cancel();
    _offlineTimer?.cancel();
    super.dispose();
  }
}
