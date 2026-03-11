import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart' show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    return android;
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyCzhgdYsLQKOQz2MmXmurwYJuaFY9rMif0',
    appId: '1:271675777606:android:b5cce9cf772bbc7ca26047',
    messagingSenderId: '271675777606',
    projectId: 'minikahoot-7a40f',
    storageBucket: 'minikahoot-7a40f.firebasestorage.app',
  );
}