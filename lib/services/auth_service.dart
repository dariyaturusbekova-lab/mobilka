import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_mode.dart';

class AuthService {
  AuthService._();

  static final AuthService instance = AuthService._();

  final StreamController<String?> _demoController =
      StreamController<String?>.broadcast();
  String? _demoUid;
  String? _demoEmail;
  static const _demoUidKey = 'demo_uid';
  static const _demoEmailKey = 'demo_email';

  Future<void> loadDemoSession() async {
    if (!AppMode.isDemo) return;
    final prefs = await SharedPreferences.getInstance();
    _demoUid = prefs.getString(_demoUidKey);
    _demoEmail = prefs.getString(_demoEmailKey);
    _demoController.add(_demoUid);
  }

  Stream<String?> authStateChanges() {
    if (AppMode.isDemo) {
      // Demo auth stream for local-only sessions.
      return _demoController.stream;
    }
    return FirebaseAuth.instance.authStateChanges().map((user) => user?.uid);
  }

  String? get currentUid {
    if (AppMode.isDemo) {
      return _demoUid;
    }
    return FirebaseAuth.instance.currentUser?.uid;
  }

  String? get currentEmail {
    if (AppMode.isDemo) {
      return _demoEmail;
    }
    return FirebaseAuth.instance.currentUser?.email;
  }

  Future<String?> registerWithEmail(String email, String password) async {
    if (AppMode.isDemo) {
      _demoUid = 'demo_${DateTime.now().millisecondsSinceEpoch}';
      _demoEmail = email;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_demoUidKey, _demoUid!);
      await prefs.setString(_demoEmailKey, _demoEmail!);
      _demoController.add(_demoUid);
      return _demoUid;
    }
    final credential = await FirebaseAuth.instance
        .createUserWithEmailAndPassword(email: email, password: password);
    return credential.user?.uid;
  }

  Future<String?> signInWithEmail(String email, String password) async {
    if (AppMode.isDemo) {
      _demoUid = 'demo_${DateTime.now().millisecondsSinceEpoch}';
      _demoEmail = email;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_demoUidKey, _demoUid!);
      await prefs.setString(_demoEmailKey, _demoEmail!);
      _demoController.add(_demoUid);
      return _demoUid;
    }
    final credential = await FirebaseAuth.instance
        .signInWithEmailAndPassword(email: email, password: password);
    return credential.user?.uid;
  }

  Future<String?> signInWithGoogle() async {
    if (AppMode.isDemo) {
      _demoUid = 'demo_google_${DateTime.now().millisecondsSinceEpoch}';
      _demoEmail = 'demo.user@grantmatch.ai';
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_demoUidKey, _demoUid!);
      await prefs.setString(_demoEmailKey, _demoEmail!);
      _demoController.add(_demoUid);
      return _demoUid;
    }
    final googleUser = await GoogleSignIn().signIn();
    if (googleUser == null) {
      return null;
    }
    final googleAuth = await googleUser.authentication;
    final credential = GoogleAuthProvider.credential(
      accessToken: googleAuth.accessToken,
      idToken: googleAuth.idToken,
    );
    final userCredential =
        await FirebaseAuth.instance.signInWithCredential(credential);
    return userCredential.user?.uid;
  }

  Future<void> signOut() async {
    if (AppMode.isDemo) {
      _demoUid = null;
      _demoEmail = null;
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_demoUidKey);
      await prefs.remove(_demoEmailKey);
      _demoController.add(null);
      return;
    }
    await FirebaseAuth.instance.signOut();
    await GoogleSignIn().signOut();
  }
}
