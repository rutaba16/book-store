import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../models/app_user.dart';
import '../services/db.dart';

/// Keeps track of who is logged in and their profile.
class AuthProvider extends ChangeNotifier {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  User? _user;
  AppUser? _profile;
  bool _disposed = false;
  bool _registering = false;

  StreamSubscription<User?>? _authSub;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _profileSub;

  AuthProvider() {
    _authSub = _auth.authStateChanges().listen(_onAuthChanged);
  }

  User? get user => _user;
  AppUser? get profile => _profile;
  String? get uid => _user?.uid;
  bool get isLoggedIn => _user != null;
  bool get isAdmin => _profile?.isAdmin ?? false;

  /// Name to show in the app (falls back to the email).
  String get displayName {
    final name = _profile?.name ?? _user?.displayName ?? '';
    if (name.trim().isNotEmpty) return name.trim();
    final email = _user?.email ?? '';
    return email.contains('@') ? email.split('@').first : 'Reader';
  }

  void _onAuthChanged(User? user) {
    _user = user;
    _profileSub?.cancel();
    _profileSub = null;
    _profile = null;
    _notify();

    if (user == null) return;

    if (!_registering) {
      _createProfileIfMissing(user);
    }

    // Listen to the profile so changes (like admin role) show up live.
    _profileSub = Db.users.doc(user.uid).snapshots().listen((snap) {
      if (!snap.exists) return;
      _profile = AppUser.fromDoc(snap);
      _notify();
      if (_profile!.isBlocked) {
        // A blocked user is signed out straight away.
        signOut();
      }
    }, onError: (Object e) => debugPrint('Profile listen error: $e'));
  }

  /// First login (also with Google) – make sure the user has a profile.
  Future<void> _createProfileIfMissing(User user) async {
    try {
      final ref = Db.users.doc(user.uid);
      final snap = await ref.get();
      if (snap.exists) return;
      await ref.set({
        if ((user.displayName ?? '').isNotEmpty) 'name': user.displayName,
        'email': user.email ?? '',
        'role': 'user',
        'isBlocked': false,
        'createdAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (e) {
      debugPrint('Could not create profile: $e');
    }
  }

  // ---------------- Actions (each returns an error message or null) ---------

  Future<String?> login(String email, String password) {
    return runSafely(() async {
      await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
    });
  }

  Future<String?> register({
    required String name,
    required String email,
    required String phone,
    required String password,
  }) {
    return runSafely(() async {
      _registering = true;
      try {
        final result = await _auth.createUserWithEmailAndPassword(
          email: email.trim(),
          password: password,
        );
        final user = result.user;
        if (user == null) return;
        await user.updateDisplayName(name.trim());
        await Db.users.doc(user.uid).set({
          'name': name.trim(),
          'email': email.trim(),
          'phone': phone.trim(),
          'role': 'user',
          'isBlocked': false,
          'createdAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      } finally {
        _registering = false;
      }
    });
  }

  Future<String?> signInWithGoogle() {
    return runSafely(
      () async {
        final provider = GoogleAuthProvider();
        provider.setCustomParameters({'prompt': 'select_account'});
        if (kIsWeb) {
          await _auth.signInWithPopup(provider);
        } else {
          await _auth.signInWithProvider(provider);
        }
      },
      timeout: const Duration(minutes: 2),
    ); // user may take time to pick an account
  }

  Future<String?> sendPasswordReset(String email) {
    return runSafely(() => _auth.sendPasswordResetEmail(email: email.trim()));
  }

  Future<void> signOut() async {
    try {
      await _auth.signOut();
    } catch (e) {
      debugPrint('Sign out error: $e');
    }
  }

  // --------------------------------------------------------------------------

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _authSub?.cancel();
    _profileSub?.cancel();
    super.dispose();
  }
}
