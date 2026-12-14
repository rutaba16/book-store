import 'package:cloud_firestore/cloud_firestore.dart';

import 'app_user.dart';
import 'parse.dart';

/// All order statuses in the order they happen.
class OrderStatus {
  static const placed = 'Placed';
  static const confirmed = 'Confirmed';
  static const shipped = 'Shipped';
  static const outForDelivery = 'Out for Delivery';
  static const delivered = 'Delivered';
  static const cancelled = 'Cancelled';

  /// The normal journey of an order (used for the tracking timeline).
  static const steps = [placed, confirmed, shipped, outForDelivery, delivered];

  static const all = [...steps, cancelled];

  static bool isActive(String status) =>
      status != delivered && status != cancelled;

  static String normalize(String raw) {
    final cleaned = raw.trim().toLowerCase().replaceAll('_', ' ');
    for (final s in all) {
      if (s.toLowerCase() == cleaned) return s;
    }
    return raw.trim().isEmpty ? placed : raw.trim();
  }
}

class OrderItem {
  final String bookId;
  final String title;
  final String author;
  final String coverUrl;
  final double price;
  final int qty;

  const OrderItem({
    required this.bookId,
    required this.title,
    required this.author,
    required this.coverUrl,
    required this.price,
    required this.qty,
  });

  double get total => price * qty;

  factory OrderItem.fromMap(Map<String, dynamic> m) => OrderItem(
    bookId: toText(m['bookId']),
    title: toText(m['title']),
    author: toText(m['author']),
    coverUrl: toText(m['coverUrl']),
    price: toDouble(m['price']),
    qty: toInt(m['qty']),
  );

  Map<String, dynamic> toMap() => {
    'bookId': bookId,
    'title': title,
    'author': author,
    'coverUrl': coverUrl,
    'price': price,
    'qty': qty,
  };
}

/// One step in the order history, e.g. "Shipped at 4:30 PM".
class StatusUpdate {
  final String status;
  final String note;
  final DateTime time;

  const StatusUpdate({
    required this.status,
    required this.note,
    required this.time,
  });

  factory StatusUpdate.fromMap(Map<String, dynamic> m) => StatusUpdate(
    status: toText(m['status']),
    note: toText(m['note']),
    time: toDate(m['time']),
  );

  /// Note: serverTimestamp() is not allowed inside arrays,
  /// so we use the phone's time for history entries.
  Map<String, dynamic> toMap() => {
    'status': status,
    'note': note,
    'time': Timestamp.fromDate(time),
  };
}

class BookOrder {
  final String id;
  final String userId;
  final String userName;
  final String userEmail;
  final List<OrderItem> items;
  final double subtotal;
  final double shipping;
  final double total;
  final Address address;
  final String paymentMethod;
  final String status;
  final List<StatusUpdate> history;
  final DateTime createdAt;

  const BookOrder({
    required this.id,
    required this.userId,
    required this.userName,
    required this.userEmail,
    required this.items,
    required this.subtotal,
    required this.shipping,
    required this.total,
    required this.address,
    required this.paymentMethod,
    required this.status,
    required this.history,
    required this.createdAt,
  });

  /// Short id that is nice to show, e.g. "#A1B2C3".
  String get shortId =>
      '#${id.length > 6 ? id.substring(0, 6).toUpperCase() : id.toUpperCase()}';

  int get itemCount => items.fold(0, (total, i) => total + i.qty);

  StatusUpdate? historyFor(String status) {
    for (final h in history) {
      if (h.status == status) return h;
    }
    return null;
  }

  factory BookOrder.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? {};
    final addressMap = d['address'] is Map
        ? Map<String, dynamic>.from(d['address'] as Map)
        : <String, dynamic>{};
    return BookOrder(
      id: doc.id,
      userId: toText(d['userId']),
      userName: toText(d['userName']),
      userEmail: toText(d['userEmail']),
      items: toMapList(d['items']).map(OrderItem.fromMap).toList(),
      subtotal: toDouble(d['subtotal']),
      shipping: toDouble(d['shipping']),
      total: toDouble(d['total']),
      address: Address.fromMap(addressMap),
      paymentMethod: toText(d['paymentMethod']),
      status: d['status'] == null
          ? OrderStatus.placed
          : OrderStatus.normalize(toText(d['status'])),
      history: toMapList(d['history']).map(StatusUpdate.fromMap).toList(),
      createdAt: toDate(d['createdAt']),
    );
  }
}
