import 'package:cloud_firestore/cloud_firestore.dart';

// Small helpers to read Firestore values safely.
// Firestore can give an int or a double for numbers, or null if a field is
// missing, so we never cast directly – that is a common cause of crashes.

double toDouble(dynamic value) {
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value) ?? 0;
  return 0;
}

int toInt(dynamic value) {
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value) ?? 0;
  return 0;
}

String toText(dynamic value) => value == null ? '' : value.toString();

bool toBool(dynamic value) => value == true;

/// Server timestamps are null for a moment right after writing,
/// so we fall back to "now" instead of crashing.
DateTime toDate(dynamic value) {
  if (value is Timestamp) return value.toDate();
  if (value is DateTime) return value;
  if (value is int) return DateTime.fromMillisecondsSinceEpoch(value);
  if (value is String) return DateTime.tryParse(value) ?? DateTime.now();
  return DateTime.now();
}

List<Map<String, dynamic>> toMapList(dynamic value) {
  if (value is! List) return [];
  return value
      .whereType<Map>()
      .map((m) => Map<String, dynamic>.from(m))
      .toList();
}
