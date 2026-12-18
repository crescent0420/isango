import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'services/app_services.dart';
import 'services/reminders.dart';
import 'services/firebase_setup.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await setUpFirebase();
  runApp(
    IsangoApp(
      services: AppServices(
        firebaseAuth: FirebaseAuth.instance,
        firestore: FirebaseFirestore.instance,
        // Reminders are phone notifications; the web has none (S2).
        reminders: kIsWeb ? NoReminders() : LocalReminders(),
      ),
    ),
  );
}
