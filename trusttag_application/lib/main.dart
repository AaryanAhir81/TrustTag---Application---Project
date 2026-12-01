import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:trusttag_application/app.dart';
import 'package:trusttag_application/firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const TrustTagApp());
}
