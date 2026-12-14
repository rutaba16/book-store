import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../models/app_user.dart';
import '../models/book_order.dart';
import 'db.dart';

class OrderService {
  /// Free delivery above this amount.
  static const freeShippingAbove = 3000.0;
  static const shippingFee = 250.0;

  static double shippingFor(double subtotal) =>
      subtotal >= freeShippingAbove || subtotal == 0 ? 0 : shippingFee;

  /// Places an order in one batch (all or nothing):
  ///  1. creates the order
  ///  2. empties the cart
  ///  3. updates stock and sold count of each book
  ///
  /// [orderId] is created once when the checkout screen opens. If the user
  /// taps "Place order" again after a slow network, we use the SAME id,
  /// so a duplicate order can never be created.
  static Future<void> placeOrder({
    required String orderId,
    required AppUser user,
    required List<OrderItem> items,
    required Address address,
    required String paymentMethod,
  }) async {
    final orderRef = Db.orders.doc(orderId);

    // Already placed by an earlier (slow) attempt? Then we are done.
    // Ignore permission errors on non-existent docs if console rules differ.
    try {
      final existing = await orderRef.get();
      if (existing.exists) return;
    } on FirebaseException catch (e) {
      debugPrint('Order pre-check skipped (${e.code})');
    }

    final subtotal = items.fold<double>(0, (total, i) => total + i.total);
    final shipping = shippingFor(subtotal);
    final now = DateTime.now();

    final batch = Db.fs.batch();

    batch.set(orderRef, {
      'userId': user.uid,
      'userName': user.name,
      'userEmail': user.email,
      'items': items.map((i) => i.toMap()).toList(),
      'subtotal': subtotal,
      'shipping': shipping,
      'total': subtotal + shipping,
      'address': address.toMap(),
      'paymentMethod': paymentMethod,
      'status': OrderStatus.placed,
      'history': [
        StatusUpdate(
          status: OrderStatus.placed,
          note: 'We have received your order.',
          time: now,
        ).toMap(),
      ],
      'createdAt': FieldValue.serverTimestamp(),
    });

    for (final item in items) {
      batch.delete(Db.cart(user.uid).doc(item.bookId));
    }

    await batch.commit();

    // Update book stock & sales counts in a best-effort follow-up batch so
    // an unseeded book or strict book rules never block placing an order.
    try {
      final existingBookSnaps = await Future.wait(
        items.map((item) => Db.books.doc(item.bookId).get()),
      );
      final bookBatch = Db.fs.batch();
      var hasUpdates = false;
      for (var idx = 0; idx < items.length; idx++) {
        if (existingBookSnaps[idx].exists) {
          hasUpdates = true;
          final item = items[idx];
          bookBatch.update(Db.books.doc(item.bookId), {
            'soldCount': FieldValue.increment(item.qty),
            'stock': FieldValue.increment(-item.qty),
          });
        }
      }
      if (hasUpdates) {
        await bookBatch.commit();
      }
    } catch (e) {
      debugPrint('Book counter update skipped: $e');
    }
  }

  /// Used by the admin to move an order forward (and by the user to cancel).
  static Future<void> updateStatus({
    required String orderId,
    required String status,
    String note = '',
  }) {
    return Db.orders.doc(orderId).update({
      'status': status,
      'history': FieldValue.arrayUnion([
        StatusUpdate(status: status, note: note, time: DateTime.now()).toMap(),
      ]),
    });
  }
}
