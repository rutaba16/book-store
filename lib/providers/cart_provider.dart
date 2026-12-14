import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../models/book.dart';
import '../models/parse.dart';
import '../services/db.dart';
import 'book_provider.dart';

class CartItem {
  final String bookId;
  final int qty;
  const CartItem({required this.bookId, required this.qty});
}

/// The cart is saved in Firestore (users/{uid}/cart), so it is the same on
/// every device. Changes show instantly because Firestore updates the local
/// copy first and syncs with the server in the background.
class CartProvider extends ChangeNotifier {
  String? _uid;
  List<CartItem> _items = [];
  bool _disposed = false;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _sub;

  List<CartItem> get items => _items;
  bool get isEmpty => _items.isEmpty;

  /// Total number of books (with quantities), for the badge.
  int get count => _items.fold(0, (total, i) => total + i.qty);

  int qtyOf(String bookId) {
    for (final i in _items) {
      if (i.bookId == bookId) return i.qty;
    }
    return 0;
  }

  bool contains(String bookId) => qtyOf(bookId) > 0;

  double subtotal(BookProvider books) {
    var total = 0.0;
    for (final item in _items) {
      final book = books.byId(item.bookId);
      if (book != null) total += book.price * item.qty;
    }
    return total;
  }

  /// True if every item in the cart exists and has sufficient stock.
  bool hasStockIssues(BookProvider books) {
    for (final item in _items) {
      final book = books.byId(item.bookId);
      if (book == null || !book.inStock || item.qty > book.stock) return true;
    }
    return false;
  }

  /// Called automatically when the user logs in or out.
  void setUser(String? uid) {
    if (uid == _uid) return;
    _uid = uid;
    _sub?.cancel();
    _sub = null;
    _items = [];

    if (uid != null) {
      _sub = Db.cart(uid).snapshots().listen((snap) {
        _items = snap.docs
            .map((d) => CartItem(bookId: d.id, qty: toInt(d.data()['qty'])))
            .where((i) => i.qty > 0)
            .toList();
        _notify();
      }, onError: (Object e) => debugPrint('Cart listen error: $e'));
    }
    // setUser runs while widgets are building, so we notify a moment later.
    Future.microtask(_notify);
  }

  void add(Book book, {int qty = 1}) {
    final uid = _uid;
    if (uid == null || qty <= 0) return;
    // increment() is safe even if the button is tapped many times quickly.
    runInBackground(
      Db.cart(uid).doc(book.id).set({
        'qty': FieldValue.increment(qty),
        'addedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true)),
    );
  }

  void addAll(Iterable<Book> books) {
    final uid = _uid;
    if (uid == null) return;
    final batch = Db.fs.batch();
    var addedAny = false;
    for (final book in books) {
      if (!book.inStock) continue;
      addedAny = true;
      batch.set(Db.cart(uid).doc(book.id), {
        'qty': FieldValue.increment(1),
        'addedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    }
    if (addedAny) runInBackground(batch.commit());
  }

  void setQty(String bookId, int qty) {
    final uid = _uid;
    if (uid == null) return;
    if (qty <= 0) {
      remove(bookId);
      return;
    }
    // Update the screen right away, then save.
    _items = [
      for (final i in _items)
        i.bookId == bookId ? CartItem(bookId: bookId, qty: qty) : i,
    ];
    _notify();
    runInBackground(
      Db.cart(uid).doc(bookId).set({'qty': qty}, SetOptions(merge: true)),
    );
  }

  void remove(String bookId) {
    final uid = _uid;
    if (uid == null) return;
    // Remove from the screen immediately (needed for swipe-to-delete),
    // then delete from the database.
    _items = _items.where((i) => i.bookId != bookId).toList();
    _notify();
    runInBackground(Db.cart(uid).doc(bookId).delete());
  }

  Future<void> clear() async {
    final uid = _uid;
    if (uid == null || _items.isEmpty) return;
    final ids = _items.map((e) => e.bookId).toList();
    _items = [];
    _notify();
    final batch = Db.fs.batch();
    for (final id in ids) {
      batch.delete(Db.cart(uid).doc(id));
    }
    await batch.commit();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _sub?.cancel();
    super.dispose();
  }
}
