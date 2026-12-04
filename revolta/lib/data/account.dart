import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

/// unavailable: Firebase or the Google provider isn't set up (no
/// google-services.json, SHA-1 missing, provider off). failed: offline or
/// anything else.
enum SignInResult { signedIn, cancelled, unavailable, failed }

/// The optional Google account that backs up one person's wallet and
/// settings in `users/{uid}`.
abstract interface class Account {
  /// The signed-in person's email; null when signed out.
  String? get email;

  /// Google's account picker, then Firebase Auth. Never throws.
  Future<SignInResult> signIn();

  /// Signs out of Firebase and Google, so the next sign-in shows the picker.
  /// Never throws.
  Future<void> signOut();

  /// users/{uid} from the server; null if there's none yet. Throws when
  /// unreachable or signed out.
  Future<Map<String, dynamic>?> read();

  /// Replaces users/{uid}; returns at once, queued while offline. Never
  /// throws.
  void write(Map<String, dynamic> backup);
}

/// The fake in tests.
class MemoryAccount implements Account {
  MemoryAccount({
    this.email,
    this.backup,
    this.signInResult = SignInResult.signedIn,
    this.readFails = false,
  });

  @override
  String? email;

  /// The users/{uid} document.
  Map<String, dynamic>? backup;

  /// What [signIn] returns.
  SignInResult signInResult;

  /// [read] throws, like being offline.
  bool readFails;

  /// Number of [write] calls.
  int writes = 0;

  @override
  Future<SignInResult> signIn() async {
    if (signInResult == SignInResult.signedIn) email ??= 'person@example.com';
    return signInResult;
  }

  @override
  Future<void> signOut() async => email = null;

  @override
  Future<Map<String, dynamic>?> read() async {
    if (readFails || email == null) throw StateError('Backup unreachable');
    return backup;
  }

  @override
  void write(Map<String, dynamic> backup) {
    writes++;
    if (email != null) this.backup = backup;
  }
}

class _FirebaseAccount implements Account {
  final _auth = FirebaseAuth.instance;

  // initialize() must run exactly once, before any other GoogleSignIn call.
  late final Future<void> _google = GoogleSignIn.instance.initialize();

  DocumentReference<Map<String, dynamic>>? get _doc {
    final uid = _auth.currentUser?.uid;
    return uid == null
        ? null
        : FirebaseFirestore.instance.collection('users').doc(uid);
  }

  @override
  String? get email => _auth.currentUser?.email;

  @override
  Future<SignInResult> signIn() async {
    try {
      await _google;
      // On Android the web client id comes from google-services.json
      // (default_web_client_id); without it this throws
      // clientConfigurationError.
      final google = await GoogleSignIn.instance.authenticate();
      await _auth.signInWithCredential(
        GoogleAuthProvider.credential(idToken: google.authentication.idToken),
      );
      return SignInResult.signedIn;
    } on GoogleSignInException catch (e) {
      debugPrint('Account: Google sign-in failed: $e');
      return switch (e.code) {
        GoogleSignInExceptionCode.canceled => SignInResult.cancelled,
        GoogleSignInExceptionCode.clientConfigurationError ||
        GoogleSignInExceptionCode.providerConfigurationError =>
          SignInResult.unavailable,
        _ => SignInResult.failed,
      };
    } on FirebaseAuthException catch (e) {
      debugPrint('Account: Firebase sign-in failed: $e');
      // Google sign-in is off in the Firebase console.
      return e.code == 'operation-not-allowed'
          ? SignInResult.unavailable
          : SignInResult.failed;
    } catch (e) {
      debugPrint('Account: sign-in failed: $e');
      return SignInResult.failed;
    }
  }

  @override
  Future<void> signOut() async {
    try {
      await _auth.signOut();
      await _google;
      await GoogleSignIn.instance.signOut();
    } catch (e) {
      debugPrint('Account: sign-out failed: $e');
    }
  }

  @override
  Future<Map<String, dynamic>?> read() async {
    final doc = _doc;
    if (doc == null) throw StateError('Not signed in');
    // Server only: a cache miss would look like "no backup" and overwrite it.
    final snapshot = await doc
        .get(const GetOptions(source: Source.server))
        .timeout(const Duration(seconds: 10));
    return snapshot.data();
  }

  // shortcut: whole backup in one document (Firestore limit 1 MiB, about 5,000 scans), move the history to a subcollection if anyone gets close
  @override
  void write(Map<String, dynamic> backup) {
    try {
      final doc = _doc;
      if (doc == null) return;
      // Not awaited: set() only completes on the server's ack, offline that's
      // never. The write is queued and sent when online.
      unawaited(
        doc.set(backup).catchError((Object e) {
          debugPrint('Account: saving the backup failed: $e');
        }),
      );
    } catch (e) {
      debugPrint('Account: saving the backup failed: $e');
    }
  }
}

/// The Firebase account if Firebase initialises, else null (sign-in then
/// answers [SignInResult.unavailable]).
Future<Account?> openAccount() async {
  try {
    // Safe after openContributions: returns the default app already there.
    // Auth's signed-in user is restored by the time this returns.
    await Firebase.initializeApp();
    return _FirebaseAccount();
  } catch (e) {
    debugPrint('Account off (Firebase not set up): $e');
    return null;
  }
}
