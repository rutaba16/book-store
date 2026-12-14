import 'package:cloud_firestore/cloud_firestore.dart';

import 'parse.dart';

class Address {
  final String id;
  final String label; // Home, Office, Other
  final String fullName;
  final String phone;
  final String line; // house / street / area
  final String city;
  final bool isDefault;

  const Address({
    required this.id,
    required this.label,
    required this.fullName,
    required this.phone,
    required this.line,
    required this.city,
    this.isDefault = false,
  });

  String get oneLine => '$line, $city';

  factory Address.fromMap(Map<String, dynamic> m) {
    return Address(
      id: toText(m['id']),
      label: m['label'] == null ? 'Home' : toText(m['label']),
      fullName: toText(m['fullName']),
      phone: toText(m['phone']),
      line: toText(m['line']),
      city: toText(m['city']),
      isDefault: toBool(m['isDefault']),
    );
  }

  Map<String, dynamic> toMap() => {
    'id': id,
    'label': label,
    'fullName': fullName,
    'phone': phone,
    'line': line,
    'city': city,
    'isDefault': isDefault,
  };

  Address copyWith({bool? isDefault}) => Address(
    id: id,
    label: label,
    fullName: fullName,
    phone: phone,
    line: line,
    city: city,
    isDefault: isDefault ?? this.isDefault,
  );
}

/// A saved payment method. For safety we never store a full card number –
/// only something like "Visa •••• 4242".
class PaymentMethod {
  final String id;
  final String type; // Card, JazzCash, EasyPaisa
  final String title; // e.g. "Visa •••• 4242"
  final String subtitle; // e.g. "Ali Khan · 08/28"
  final bool isDefault;

  const PaymentMethod({
    required this.id,
    required this.type,
    required this.title,
    required this.subtitle,
    this.isDefault = false,
  });

  /// Cash on delivery is always available, so it is not saved in the database.
  static const cashOnDelivery = PaymentMethod(
    id: 'cod',
    type: 'Cash on Delivery',
    title: 'Cash on Delivery',
    subtitle: 'Pay when your books arrive',
  );

  factory PaymentMethod.fromMap(Map<String, dynamic> m) {
    return PaymentMethod(
      id: toText(m['id']),
      type: toText(m['type']),
      title: toText(m['title']),
      subtitle: toText(m['subtitle']),
      isDefault: toBool(m['isDefault']),
    );
  }

  Map<String, dynamic> toMap() => {
    'id': id,
    'type': type,
    'title': title,
    'subtitle': subtitle,
    'isDefault': isDefault,
  };

  PaymentMethod copyWith({bool? isDefault}) => PaymentMethod(
    id: id,
    type: type,
    title: title,
    subtitle: subtitle,
    isDefault: isDefault ?? this.isDefault,
  );
}

class AppUser {
  final String uid;
  final String name;
  final String email;
  final String phone;
  final String role; // "user" or "admin"
  final bool isBlocked;
  final List<Address> addresses;
  final List<PaymentMethod> paymentMethods;
  final DateTime createdAt;

  const AppUser({
    required this.uid,
    required this.name,
    required this.email,
    required this.phone,
    required this.role,
    required this.isBlocked,
    required this.addresses,
    required this.paymentMethods,
    required this.createdAt,
  });

  bool get isAdmin => role == 'admin';

  Address? get defaultAddress {
    if (addresses.isEmpty) return null;
    return addresses.firstWhere(
      (a) => a.isDefault,
      orElse: () => addresses.first,
    );
  }

  factory AppUser.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? {};
    return AppUser(
      uid: doc.id,
      name: toText(d['name']),
      email: toText(d['email']),
      phone: toText(d['phone']),
      role: d['role'] == 'admin' ? 'admin' : 'user',
      isBlocked: toBool(d['isBlocked']),
      addresses: toMapList(d['addresses']).map(Address.fromMap).toList(),
      paymentMethods: toMapList(d['paymentMethods'])
          .map(PaymentMethod.fromMap)
          .toList(),
      createdAt: toDate(d['createdAt']),
    );
  }
}
