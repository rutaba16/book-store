import 'package:cloud_firestore/cloud_firestore.dart';

import 'parse.dart';

class Book {
  final String id;
  final String title;
  final String author;
  final String genre;
  final String description;
  final String coverUrl;
  final String language;
  final double price;
  final double rating; // average rating (0 - 5)
  final int ratingCount;
  final int soldCount; // used for "popularity"
  final int stock;
  final int pages;
  final bool isBestseller;
  final DateTime releaseDate;
  final DateTime createdAt;

  const Book({
    required this.id,
    required this.title,
    required this.author,
    required this.genre,
    required this.description,
    required this.coverUrl,
    required this.language,
    required this.price,
    required this.rating,
    required this.ratingCount,
    required this.soldCount,
    required this.stock,
    required this.pages,
    required this.isBestseller,
    required this.releaseDate,
    required this.createdAt,
  });

  bool get inStock => stock > 0;

  factory Book.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? {};
    return Book(
      id: doc.id,
      title: toText(d['title']),
      author: toText(d['author']),
      genre: toText(d['genre']),
      description: toText(d['description']),
      coverUrl: toText(d['coverUrl']),
      language: d['language'] == null ? 'English' : toText(d['language']),
      price: toDouble(d['price']),
      rating: toDouble(d['rating']),
      ratingCount: toInt(d['ratingCount']),
      soldCount: toInt(d['soldCount']),
      stock: toInt(d['stock']),
      pages: toInt(d['pages']),
      isBestseller: toBool(d['isBestseller']),
      releaseDate: toDate(d['releaseDate']),
      createdAt: toDate(d['createdAt']),
    );
  }

  /// Fields the admin can edit. Rating / sold count are updated separately.
  Map<String, dynamic> toEditableMap() {
    return {
      'title': title,
      'titleLower': title.toLowerCase(),
      'author': author,
      'genre': genre,
      'description': description,
      'coverUrl': coverUrl,
      'language': language,
      'price': price,
      'stock': stock,
      'pages': pages,
      'isBestseller': isBestseller,
      'releaseDate': Timestamp.fromDate(releaseDate),
    };
  }
}
