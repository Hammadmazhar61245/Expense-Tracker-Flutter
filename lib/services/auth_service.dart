import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../database/db_helper.dart';

/// Signed-in user info exposed to the UI (works identically for both
/// Firebase Auth and local SQLite mode).
class AppUser {
  final String uid;
  final String fullName;
  final String email;
  final bool isFirebaseUser;

  const AppUser({
    required this.uid,
    required this.fullName,
    required this.email,
    required this.isFirebaseUser,
  });
}

/// Dual-mode authentication service.
///
/// - Right now (`useFirebaseAuth = false`), accounts are stored locally in
///   `sqflite` and sessions persist via `SharedPreferences`, so you can test
///   Login, Sign up, and Profile immediately without Firebase setup.
/// - When you are ready to enable Firebase Auth:
///   1. Run `flutterfire configure` to generate `lib/firebase_options.dart`.
///   2. In `main.dart`, uncomment `Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform)`.
///   3. Flip `useFirebaseAuth` below to `true`.
class AuthService {
  AuthService._internal();
  static final AuthService instance = AuthService._internal();

  /// Flip this to `true` after running `flutterfire configure`.
  static const bool useFirebaseAuth = false;

  static const _prefLoggedIn = 'local_auth_logged_in';
  static const _prefName = 'local_auth_name';
  static const _prefEmail = 'local_auth_email';

  bool get isFirebaseReady => useFirebaseAuth && Firebase.apps.isNotEmpty;

  /// Restore previously logged-in user on app start.
  Future<AppUser?> getCurrentUser() async {
    if (isFirebaseReady) {
      final fbUser = FirebaseAuth.instance.currentUser;
      if (fbUser == null) return null;
      return AppUser(
        uid: fbUser.uid,
        fullName: fbUser.displayName?.isNotEmpty == true
            ? fbUser.displayName!
            : 'Expense User',
        email: fbUser.email ?? '',
        isFirebaseUser: true,
      );
    }

    final prefs = await SharedPreferences.getInstance();
    final isLoggedIn = prefs.getBool(_prefLoggedIn) ?? false;
    if (!isLoggedIn) return null;

    return AppUser(
      uid: 'local-user',
      fullName: prefs.getString(_prefName) ?? 'Hammad',
      email: prefs.getString(_prefEmail) ?? 'you@email.com',
      isFirebaseUser: false,
    );
  }

  /// Sign in with email and password.
  Future<AppUser> signIn({
    required String email,
    required String password,
  }) async {
    final cleanEmail = email.trim().toLowerCase();

    if (isFirebaseReady) {
      try {
        final credential = await FirebaseAuth.instance
            .signInWithEmailAndPassword(email: cleanEmail, password: password);
        final fbUser = credential.user!;
        return AppUser(
          uid: fbUser.uid,
          fullName: fbUser.displayName?.isNotEmpty == true
              ? fbUser.displayName!
              : cleanEmail.split('@').first,
          email: fbUser.email ?? cleanEmail,
          isFirebaseUser: true,
        );
      } on FirebaseAuthException catch (e) {
        throw AuthException(_mapFirebaseError(e));
      }
    }

    // Local SQLite auth fallback
    final existing = await DatabaseHelper.instance.findLocalUserByEmail(cleanEmail);
    String displayName;

    if (existing != null) {
      if (existing['password'] != password) {
        throw const AuthException('Incorrect password. Please try again.');
      }
      displayName = (existing['full_name'] as String?) ?? 'User';
    } else {
      // Allow smooth demo login in local mode by auto-creating the local profile
      // if no account exists yet, so viva demos never get stuck.
      displayName = _nameFromEmail(cleanEmail);
      await DatabaseHelper.instance.createLocalUser(
        fullName: displayName,
        email: cleanEmail,
        password: password,
      );
    }

    await _saveLocalSession(fullName: displayName, email: cleanEmail);
    return AppUser(
      uid: 'local-$cleanEmail',
      fullName: displayName,
      email: cleanEmail,
      isFirebaseUser: false,
    );
  }

  /// Create a new account with full name, email, and password.
  Future<AppUser> signUp({
    required String fullName,
    required String email,
    required String password,
  }) async {
    final cleanName = fullName.trim();
    final cleanEmail = email.trim().toLowerCase();

    if (isFirebaseReady) {
      try {
        final credential = await FirebaseAuth.instance
            .createUserWithEmailAndPassword(
          email: cleanEmail,
          password: password,
        );
        final fbUser = credential.user!;
        await fbUser.updateDisplayName(cleanName);
        return AppUser(
          uid: fbUser.uid,
          fullName: cleanName,
          email: fbUser.email ?? cleanEmail,
          isFirebaseUser: true,
        );
      } on FirebaseAuthException catch (e) {
        throw AuthException(_mapFirebaseError(e));
      }
    }

    // Local SQLite auth fallback
    final existing = await DatabaseHelper.instance.findLocalUserByEmail(cleanEmail);
    if (existing != null) {
      throw const AuthException(
        'An account with this email already exists. Please log in.',
      );
    }

    await DatabaseHelper.instance.createLocalUser(
      fullName: cleanName,
      email: cleanEmail,
      password: password,
    );

    await _saveLocalSession(fullName: cleanName, email: cleanEmail);
    return AppUser(
      uid: 'local-$cleanEmail',
      fullName: cleanName,
      email: cleanEmail,
      isFirebaseUser: false,
    );
  }

  Future<void> signOut() async {
    if (isFirebaseReady) {
      await FirebaseAuth.instance.signOut();
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefLoggedIn, false);
  }

  Future<void> _saveLocalSession({
    required String fullName,
    required String email,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefLoggedIn, true);
    await prefs.setString(_prefName, fullName);
    await prefs.setString(_prefEmail, email);
  }

  String _nameFromEmail(String email) {
    final prefix = email.split('@').first;
    if (prefix.isEmpty) return 'Hammad';
    return prefix[0].toUpperCase() + prefix.substring(1);
  }

  String _mapFirebaseError(FirebaseAuthException e) {
    switch (e.code) {
      case 'user-not-found':
      case 'invalid-credential':
        return 'Invalid email or password.';
      case 'wrong-password':
        return 'Incorrect password. Please try again.';
      case 'email-already-in-use':
        return 'That email is already registered.';
      case 'weak-password':
        return 'Password should be at least 6 characters.';
      case 'invalid-email':
        return 'Please enter a valid email address.';
      default:
        return e.message ?? 'Authentication failed. Please try again.';
    }
  }
}

class AuthException implements Exception {
  final String message;
  const AuthException(this.message);

  @override
  String toString() => message;
}
