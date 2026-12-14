import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../services/db.dart';

/// Wishlist = books the user wants to buy later (users/{uid}/wishlist).
class WishlistProvider extends ChangeNotifier {
  String? _uid;
  List<String> _ids = []; // newest first
  bool _disposed = false;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _sub;

  List<String> get ids => _ids;
  int get count => _ids.length;
  bool contains(String bookId) => _ids.contains(bookId);

  void setUser(String? uid) {
    if (uid == _uid) return;
    _uid = uid;
    _sub?.cancel();
    _sub = null;
    _ids = [];

    if (uid != null) {
      _sub = Db.wishlist(uid)
          .orderBy('addedAt', descending: true)
          .snapshots()
          .listen((snap) {
            _ids = snap.docs.map((d) => d.id).toList();
            _notify();
          }, onError: (Object e) => debugPrint('Wishlist listen error: $e'));
    }
    Future.microtask(_notify);
  }

  /// Returns true if the book is now in the wishlist.
  bool toggle(String bookId) {
    final uid = _uid;
    if (uid == null) return false;
    final ref = Db.wishlist(uid).doc(bookId);
    if (contains(bookId)) {
      runInBackground(ref.delete());
      return false;
    }
    runInBackground(ref.set({'addedAt': FieldValue.serverTimestamp()}));
    return true;
  }

  void remove(String bookId) {
    final uid = _uid;
    if (uid == null) return;
    runInBackground(Db.wishlist(uid).doc(bookId).delete());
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
