import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import 'firebase_options_live.dart';

/// Which Firebase the app talks to, chosen when the app is built:
///
/// - `flutter run` / `flutter build` (default): the Firebase **emulators** on
///   the developer's computer. Nothing real is touched.
/// - `--dart-define=FIREBASE_ENV=live`: the live project (Step 7). The
///   deploy and release workflows build this way.
const firebaseEnv = String.fromEnvironment(
  'FIREBASE_ENV',
  defaultValue: 'emulator',
);

/// True when the app uses the live Firebase project.
const usesLiveFirebase = firebaseEnv == 'live';

/// Emulator settings. Start the emulators with:
///
///     firebase emulators:start --only auth,firestore --project demo-isango
///
/// A project id that starts with `demo-` can only ever reach the emulators,
/// so these settings are safe to commit and contain no secret.
const _demoOptions = FirebaseOptions(
  apiKey: 'demo-api-key',
  appId: '1:000000000000:web:0000000000000000',
  messagingSenderId: '000000000000',
  projectId: 'demo-isango',
);

/// Starts Firebase: the live project, or the local emulators.
Future<void> setUpFirebase() async {
  if (usesLiveFirebase) {
    await Firebase.initializeApp(options: LiveFirebaseOptions.currentPlatform);
    return;
  }
  await Firebase.initializeApp(options: _demoOptions);

  // The Android emulator reaches the computer at 10.0.2.2; web and desktop
  // use localhost. Override with --dart-define=EMULATOR_HOST=192.168.x.x to
  // test on a real phone on the same Wi-Fi.
  const override = String.fromEnvironment('EMULATOR_HOST');
  final host = override.isNotEmpty
      ? override
      : (!kIsWeb && defaultTargetPlatform == TargetPlatform.android)
      ? '10.0.2.2'
      : 'localhost';

  await FirebaseAuth.instance.useAuthEmulator(host, 9099);
  FirebaseFirestore.instance.useFirestoreEmulator(host, 8080);
}
