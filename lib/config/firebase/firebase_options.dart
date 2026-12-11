import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (defaultTargetPlatform == TargetPlatform.android) return android;
    throw UnsupportedError(
      'Firebase is configured for the Twimzi Android application only.',
    );
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyDLBrDYKhPXS3jBjgSzrVlY7jKPWanAgW0',
    appId: '1:1097004014699:android:24661afc64b07157d0652e',
    messagingSenderId: '1097004014699',
    projectId: 'twimzi',
    storageBucket: 'twimzi.firebasestorage.app',
  );
}
