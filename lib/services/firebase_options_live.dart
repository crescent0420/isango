import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

/// The live Firebase project "Isango App" (project id isango-app-3d075).
///
/// These values only tell the app WHICH project to talk to. They are not
/// passwords: Firebase sends them to every visitor's browser anyway. What
/// protects the data is firestore.rules (Step 3), which the server checks
/// on every read and write.
/// (Firebase docs: https://firebase.google.com/docs/projects/api-keys)
class LiveFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) return web;
    if (defaultTargetPlatform == TargetPlatform.android) return android;
    throw UnsupportedError(
      'The live build supports the web and Android. iPhone is built in CI '
      'only, without a live Firebase app (see docs/requirements.md).',
    );
  }

  static const web = FirebaseOptions(
    apiKey: 'AIzaSyB01OHh2ud-GJa531O9wTWGh97W3VSFMns',
    appId: '1:927036988773:web:9c0ad311a932aa6a0a958c',
    messagingSenderId: '927036988773',
    projectId: 'isango-app-3d075',
    authDomain: 'isango-app-3d075.firebaseapp.com',
    storageBucket: 'isango-app-3d075.firebasestorage.app',
  );

  /// Android app io.github.crescent0420.isango.
  static const android = FirebaseOptions(
    apiKey: 'AIzaSyCQwHL4L4W0UFyeXQLBkmNcQqWrgJG9LGs',
    appId: '1:927036988773:android:96c4e55a1126480c0a958c',
    messagingSenderId: '927036988773',
    projectId: 'isango-app-3d075',
    storageBucket: 'isango-app-3d075.firebasestorage.app',
  );
}
