// File generated for TrustTag Admin Desktop
// ignore_for_file: type=lint
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

/// Default [FirebaseOptions] for use with TrustTag Admin desktop app.
class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.windows:
        return windows;
      case TargetPlatform.macOS:
        return macos;
      case TargetPlatform.linux:
        return linux;
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      default:
        return windows;
    }
  }

  static const FirebaseOptions windows = FirebaseOptions(
    apiKey: 'AIzaSyBlO0yWrUysyFEvzsF494kGZORfTRy19z0',
    appId: '1:451098534108:web:652503fd6f9a3d2fb81419',
    messagingSenderId: '451098534108',
    projectId: 'trusttag-project',
    authDomain: 'trusttag-project.firebaseapp.com',
    storageBucket: 'trusttag-project.firebasestorage.app',
    measurementId: 'G-NMXQSG7WQT',
  );

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyBlO0yWrUysyFEvzsF494kGZORfTRy19z0',
    appId: '1:451098534108:web:652503fd6f9a3d2fb81419',
    messagingSenderId: '451098534108',
    projectId: 'trusttag-project',
    authDomain: 'trusttag-project.firebaseapp.com',
    storageBucket: 'trusttag-project.firebasestorage.app',
    measurementId: 'G-SHRY50W9JS',
  );

  static const FirebaseOptions macos = FirebaseOptions(
    apiKey: 'AIzaSyAayrsnVkVZ45ENGqxUyxTzBcFVm3XtId4',
    appId: '1:451098534108:ios:ef42406f28f2249fb81419',
    messagingSenderId: '451098534108',
    projectId: 'trusttag-project',
    storageBucket: 'trusttag-project.firebasestorage.app',
    iosBundleId: 'com.example.trusttagAdmin',
  );

  static const FirebaseOptions linux = FirebaseOptions(
    apiKey: 'AIzaSyBlO0yWrUysyFEvzsF494kGZORfTRy19z0',
    appId: '1:451098534108:web:652503fd6f9a3d2fb81419',
    messagingSenderId: '451098534108',
    projectId: 'trusttag-project',
    authDomain: 'trusttag-project.firebaseapp.com',
    storageBucket: 'trusttag-project.firebasestorage.app',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyC_GNRbFmG-d0ECBeT5NnPSNkL6PDWFQGM',
    appId: '1:451098534108:android:842ead46e9a9d27ab81419',
    messagingSenderId: '451098534108',
    projectId: 'trusttag-project',
    storageBucket: 'trusttag-project.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyAayrsnVkVZ45ENGqxUyxTzBcFVm3XtId4',
    appId: '1:451098534108:ios:ef42406f28f2249fb81419',
    messagingSenderId: '451098534108',
    projectId: 'trusttag-project',
    storageBucket: 'trusttag-project.firebasestorage.app',
    iosBundleId: 'com.example.trusttagAdmin',
  );
}
