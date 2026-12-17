import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:local_auth/local_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../firebase_options.dart';

class Auth {
  static bool available = false;

  static Future<void> init() async {
    try {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
      if (!kIsWeb) {
        const id = String.fromEnvironment('GOOGLE_SERVER_CLIENT_ID');
        await GoogleSignIn.instance.initialize(
          serverClientId: id.isEmpty ? null : id,
        );
      }
      available = true;
    } catch (e) {
      debugPrint('Offline-Modus: $e');
    }
  }

  static User? get user => available ? FirebaseAuth.instance.currentUser : null;

  static Future<void> signInWithGoogle() async {
    if (kIsWeb) {
      await FirebaseAuth.instance.signInWithPopup(GoogleAuthProvider());
      return;
    }
    final account = await GoogleSignIn.instance.authenticate();
    await FirebaseAuth.instance.signInWithCredential(
      GoogleAuthProvider.credential(idToken: account.authentication.idToken),
    );
  }

  static Future<void> signOut() async {
    if (!kIsWeb) await GoogleSignIn.instance.signOut();
    await FirebaseAuth.instance.signOut();
  }
}

/// Face ID / Fingerabdruck als App-Sperre.
class BiometricLock {
  static const _key = 'biometricLock';

  static Future<bool> get enabled async =>
      (await SharedPreferences.getInstance()).getBool(_key) ?? false;

  static Future<bool> unlock() async {
    try {
      return await LocalAuthentication().authenticate(
        localizedReason: 'Dart-App entsperren',
        persistAcrossBackgrounding: true,
      );
    } catch (_) {
      return false;
    }
  }

  /// Ändern nur nach erfolgreicher Prüfung.
  static Future<bool> setEnabled(bool value) async {
    if (!await unlock()) return false;
    await (await SharedPreferences.getInstance()).setBool(_key, value);
    return true;
  }
}
