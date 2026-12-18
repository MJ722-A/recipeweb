import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart' show kIsWeb;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    throw UnsupportedError(
      'DefaultFirebaseOptions are configured for Web only.',
    );
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyDSvn78Nd0tOeff30OaQvFhoxEOJKh-PY4',
    appId: '1:687817856849:web:bdaf7baec3279c7d362570',
    messagingSenderId: '687817856849',
    projectId: 'myprojent',
    authDomain: 'myprojent.firebaseapp.com',
    databaseURL: 'https://myprojent-default-rtdb.asia-southeast1.firebasedatabase.app',
    storageBucket: 'myprojent.firebasestorage.app',
  );
}
