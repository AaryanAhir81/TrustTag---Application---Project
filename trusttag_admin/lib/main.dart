import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:trusttag_admin/app.dart';
import 'package:trusttag_admin/firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
    }
  } catch (e) {
    debugPrint('Firebase initialization warning: $e');
  }
  runApp(const TrustTagAdminApp());
}
