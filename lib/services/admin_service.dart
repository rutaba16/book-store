import 'package:cloud_firestore/cloud_firestore.dart';

import '../data/sample_books.dart';
import '../models/book.dart';
import 'db.dart';

class AdminService {
  static Future<void> addBook(Book book) {
    return Db.books.add({
      ...book.toEditableMap(),
      'rating': 0,
      'ratingCount': 0,
      'soldCount': 0,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  static Future<void> updateBook(Book book) async {
    final ref = Db.books.doc(book.id);
    final snap = await ref.get();
    if (!snap.exists) {
      return ref.set({
        ...book.toEditableMap(),
        'rating': book.rating,
        'ratingCount': book.ratingCount,
        'soldCount': book.soldCount,
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
    return ref.update({
      ...book.toEditableMap(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  static Future<void> deleteBook(String bookId) {
    return Db.books.doc(bookId).delete();
  }

  static Future<void> setRole(String uid, String role) {
    return Db.users.doc(uid).update({'role': role});
  }

  static Future<void> setBlocked(String uid, bool blocked) {
    return Db.users.doc(uid).update({'isBlocked': blocked});
  }

  /// Adds the sample books so the app is not empty for the demo.
  /// Fixed ids are used, so pressing the button twice will not create copies,
  /// and existing ratings / sales counts on already-seeded books are preserved.
  static Future<void> loadSampleBooks() async {
    final existingSnap = await Db.books.get();
    final existingIds = existingSnap.docs.map((d) => d.id).toSet();

    final batch = Db.fs.batch();
    for (final b in sampleBooks) {
      final id = b['id'] as String;
      final title = b['title'] as String;
      final data = <String, dynamic>{
        'title': title,
        'titleLower': title.toLowerCase(),
        'author': b['author'],
        'genre': b['genre'],
        'description': b['description'],
        'coverUrl': b['coverUrl'],
        'language': 'English',
        'price': b['price'],
        'stock': b['stock'],
        'pages': b['pages'],
        'isBestseller': b['isBestseller'],
        'releaseDate': Timestamp.fromDate(b['releaseDate'] as DateTime),
      };

      if (!existingIds.contains(id)) {
        data['soldCount'] = b['soldCount'] ?? 0;
        data['rating'] = b['rating'] ?? 0;
        data['ratingCount'] = b['ratingCount'] ?? 0;
        data['createdAt'] = FieldValue.serverTimestamp();
      } else {
        data['updatedAt'] = FieldValue.serverTimestamp();
      }

      batch.set(Db.books.doc(id), data, SetOptions(merge: true));
    }
    await batch.commit();
  }
}
