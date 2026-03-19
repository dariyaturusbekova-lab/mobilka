import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'app.dart';
import 'firebase_options.dart';
import 'services/app_mode.dart';
import 'services/auth_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    AppMode.firebaseReady = true;
  } catch (_) {
    AppMode.firebaseReady = false;
  }

  await AuthService.instance.loadDemoSession();

  runApp(const GrantMatchApp());
}
