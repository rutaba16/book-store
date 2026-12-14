import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/parse.dart';
import 'db.dart';

class ReviewService {
  /// Saves (or edits) the user's review and updates the book's average rating.
  /// A transaction is used so two people reviewing at the same time
  /// can't mess up the average.
  static Future<void> submit({
    required String bookId,
    required String userId,
    required String userName,
    required int rating,
    required String comment,
  }) {
    final bookRef = Db.books.doc(bookId);
    final reviewRef = Db.reviews(bookId).doc(userId);

    return Db.fs.runTransaction((tx) async {
      final bookSnap = await tx.get(bookRef);
      final reviewSnap = await tx.get(reviewRef);
      if (!bookSnap.exists) {
        throw FirebaseException(plugin: 'cloud_firestore', code: 'not-found');
      }

      final bookData = bookSnap.data() ?? {};
      var count = toInt(bookData['ratingCount']);
      var total = toDouble(bookData['rating']) * count;

      if (reviewSnap.exists) {
        // Editing: remove the old rating first.
        total -= toInt(reviewSnap.data()?['rating']);
      } else {
        count += 1;
      }
      total += rating;
      final average = count <= 0 ? 0.0 : (total / count).clamp(0.0, 5.0);

      final reviewData = <String, dynamic>{
        'userName': userName,
        'rating': rating,
        'comment': comment,
        'updatedAt': FieldValue.serverTimestamp(),
      };
      if (!reviewSnap.exists) {
        reviewData['likes'] = <String>[];
        reviewData['createdAt'] = FieldValue.serverTimestamp();
      }

      tx.set(reviewRef, reviewData, SetOptions(merge: true));
      tx.update(bookRef, {
        'rating': double.parse(average.toStringAsFixed(2)),
        'ratingCount': count,
      });
    });
  }

  /// Deletes a review and recalculates the book's average rating safely.
  static Future<void> deleteReview({
    required String bookId,
    required String userId,
  }) {
    final bookRef = Db.books.doc(bookId);
    final reviewRef = Db.reviews(bookId).doc(userId);

    return Db.fs.runTransaction((tx) async {
      final bookSnap = await tx.get(bookRef);
      final reviewSnap = await tx.get(reviewRef);
      if (!reviewSnap.exists) return;

      tx.delete(reviewRef);

      if (!bookSnap.exists) return;
      final bookData = bookSnap.data() ?? {};
      final oldRating = toInt(reviewSnap.data()?['rating']);
      var count = toInt(bookData['ratingCount']);
      var total = toDouble(bookData['rating']) * count;

      count = (count - 1).clamp(0, 1000000);
      total = (total - oldRating).clamp(0.0, double.infinity);
      final average = count == 0 ? 0.0 : (total / count).clamp(0.0, 5.0);

      tx.update(bookRef, {
        'rating': double.parse(average.toStringAsFixed(2)),
        'ratingCount': count,
      });
    });
  }

  /// Like / unlike. arrayUnion and arrayRemove are safe even if the
  /// user taps many times quickly – the same id is never added twice.
  static void toggleLike({
    required String bookId,
    required String reviewUserId,
    required String myUid,
    required bool currentlyLiked,
  }) {
    runInBackground(
      Db.reviews(bookId).doc(reviewUserId).update({
        'likes': currentlyLiked
            ? FieldValue.arrayRemove([myUid])
            : FieldValue.arrayUnion([myUid]),
      }),
    );
  }
}
