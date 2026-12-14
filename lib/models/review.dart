import 'package:cloud_firestore/cloud_firestore.dart';

import 'parse.dart';

/// One review per user per book. The document id is the user's id.
class Review {
  final String userId;
  final String userName;
  final int rating;
  final String comment;
  final List<String> likes; // ids of users who liked this review
  final DateTime createdAt;

  const Review({
    required this.userId,
    required this.userName,
    required this.rating,
    required this.comment,
    required this.likes,
    required this.createdAt,
  });

  bool isLikedBy(String? uid) => uid != null && likes.contains(uid);

  factory Review.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? {};
    final rawLikes = d['likes'];
    return Review(
      userId: doc.id,
      userName: d['userName'] == null ? 'Reader' : toText(d['userName']),
      rating: toInt(d['rating']).clamp(1, 5).toInt(),
      comment: toText(d['comment']),
      likes: rawLikes is List ? rawLikes.map((e) => e.toString()).toList() : [],
      createdAt: toDate(d['createdAt']),
    );
  }
}
