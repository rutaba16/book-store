import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

/// One place for all database paths, so we never mistype a collection name.
///
/// books/{bookId}
/// books/{bookId}/reviews/{userId}
/// users/{uid}
/// users/{uid}/cart/{bookId}
/// users/{uid}/wishlist/{bookId}
/// orders/{orderId}
class Db {
  static FirebaseFirestore get fs => FirebaseFirestore.instance;

  static CollectionReference<Map<String, dynamic>> get books =>
      fs.collection('books');

  static CollectionReference<Map<String, dynamic>> get users =>
      fs.collection('users');

  static CollectionReference<Map<String, dynamic>> get orders =>
      fs.collection('orders');

  static CollectionReference<Map<String, dynamic>> cart(String uid) =>
      users.doc(uid).collection('cart');

  static CollectionReference<Map<String, dynamic>> wishlist(String uid) =>
      users.doc(uid).collection('wishlist');

  static CollectionReference<Map<String, dynamic>> reviews(String bookId) =>
      books.doc(bookId).collection('reviews');
}

/// Runs a network call safely:
///  * adds a timeout so the app never waits forever,
///  * catches every error so the app never crashes,
///  * returns a friendly message (or null when everything went fine).
///
/// Usage:
///   final error = await runSafely(() => something());
///   if (error != null) showMessage(context, error, error: true);
Future<String?> runSafely(
  Future<void> Function() action, {
  Duration timeout = const Duration(seconds: 20),
}) async {
  try {
    await action().timeout(timeout);
    return null;
  } on TimeoutException {
    return 'The server is taking too long. Please check your internet and try again.';
  } on FirebaseAuthException catch (e) {
    return authErrorMessage(e.code);
  } on FirebaseException catch (e) {
    return databaseErrorMessage(e.code);
  } catch (e) {
    debugPrint('runSafely error: $e');
    return 'Something went wrong. Please try again.';
  }
}

/// For quick writes (cart, wishlist, likes) we don't wait for the server.
/// Firestore saves the change on the phone right away and syncs it
/// when internet is available. We just make sure an error never crashes the app.
void runInBackground(Future<void> future) {
  future.catchError((Object e) {
    debugPrint('Background write failed: $e');
  });
}

String authErrorMessage(String code) {
  switch (code) {
    case 'invalid-email':
      return 'This email address is not valid.';
    case 'user-disabled':
      return 'This account has been disabled.';
    case 'user-not-found':
    case 'wrong-password':
    case 'invalid-credential':
    case 'INVALID_LOGIN_CREDENTIALS':
      return 'Email or password is incorrect.';
    case 'email-already-in-use':
      return 'An account already exists with this email.';
    case 'weak-password':
      return 'Password is too weak. Use at least 6 characters.';
    case 'too-many-requests':
      return 'Too many attempts. Please wait a minute and try again.';
    case 'network-request-failed':
      return 'No internet connection. Please try again.';
    case 'popup-closed-by-user':
    case 'web-context-canceled':
    case 'canceled':
      return 'Sign in was cancelled.';
    case 'account-exists-with-different-credential':
      return 'This email is already registered with another sign-in method.';
    case 'operation-not-allowed':
      return 'This sign-in method is not enabled in Firebase yet.';
    default:
      return 'Could not sign you in ($code). Please try again.';
  }
}

String databaseErrorMessage(String code) {
  switch (code) {
    case 'permission-denied':
      return 'You are not allowed to do this.';
    case 'unavailable':
      return 'Server is not reachable right now. Please check your internet.';
    case 'not-found':
      return 'This item no longer exists.';
    case 'deadline-exceeded':
      return 'The request took too long. Please try again.';
    case 'aborted':
      return 'Too many changes at once. Please try again.';
    default:
      return 'Something went wrong ($code). Please try again.';
  }
}

bool isPermissionError(Object? error) =>
    error is FirebaseException && error.code == 'permission-denied';

String streamErrorMessage(Object? error, {bool admin = false}) {
  if (error is FirebaseException) {
    switch (error.code) {
      case 'permission-denied':
        return admin
            ? 'Firestore permission denied. Verify your account has role "admin" and publish firestore.rules in Firebase Console.'
            : 'You do not have permission to view this data. Check Firestore security rules.';
      case 'failed-precondition':
        return 'Database query requires setup or an index (${error.code}).';
      case 'unavailable':
        return 'Server is not reachable right now. Please check your internet.';
      case 'unauthenticated':
        return 'Please sign in again to continue.';
      default:
        return 'Database error (${error.code}). Please try again.';
    }
  }
  return 'Could not load data. Please check your internet and try again.';
}
