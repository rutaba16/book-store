import '../models/app_user.dart';
import 'db.dart';

/// Saves profile, addresses and payment methods of the logged-in user.
/// Addresses and payment methods are small lists, so they are stored
/// inside the user document itself.
class UserService {
  static Future<void> updateProfile({
    required String uid,
    required String name,
    required String phone,
  }) {
    return Db.users.doc(uid).update({'name': name, 'phone': phone});
  }

  static Future<void> saveAddresses(String uid, List<Address> list) {
    return Db.users.doc(uid).update({
      'addresses': _withOneDefault(list).map((a) => a.toMap()).toList(),
    });
  }

  static Future<void> savePaymentMethods(String uid, List<PaymentMethod> list) {
    final fixed = <PaymentMethod>[];
    final hasDefault = list.any((p) => p.isDefault);
    for (var i = 0; i < list.length; i++) {
      fixed.add(list[i].copyWith(isDefault: hasDefault ? null : i == 0));
    }
    return Db.users.doc(uid).update({
      'paymentMethods': fixed.map((p) => p.toMap()).toList(),
    });
  }

  /// Makes sure exactly one address is marked as default.
  static List<Address> _withOneDefault(List<Address> list) {
    if (list.isEmpty) return list;
    final defaultIndex = list.indexWhere((a) => a.isDefault);
    final keep = defaultIndex == -1 ? 0 : defaultIndex;
    return [
      for (var i = 0; i < list.length; i++)
        list[i].copyWith(isDefault: i == keep),
    ];
  }
}
