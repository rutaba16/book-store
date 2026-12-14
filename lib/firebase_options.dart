import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

/// Default [FirebaseOptions] for use with your Firebase apps.
class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      case TargetPlatform.macOS:
        throw UnsupportedError(
          'DefaultFirebaseOptions have not been configured for macOS.',
        );
      case TargetPlatform.windows:
        throw UnsupportedError(
          'DefaultFirebaseOptions have not been configured for Windows.',
        );
      case TargetPlatform.linux:
        throw UnsupportedError(
          'DefaultFirebaseOptions have not been configured for Linux.',
        );
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not supported for this platform.',
        );
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyC7FKutl3aPuZnMYSkdlmf9NZ46YCbBxHo',
    appId: '1:644741916046:web:d40075ac31511cfa7730df',
    messagingSenderId: '644741916046',
    projectId: 'bookstore-a9be8',
    authDomain: 'bookstore-a9be8.firebaseapp.com',
    storageBucket: 'bookstore-a9be8.firebasestorage.app',
    measurementId: 'G-880FCB1TEP',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyDCcf_NSRVx2qGOvXGw_6cQk5GmPhpS5NI',
    appId: '1:644741916046:android:68b10b1c09a3960f7730df',
    messagingSenderId: '644741916046',
    projectId: 'bookstore-a9be8',
    storageBucket: 'bookstore-a9be8.firebasestorage.app',
  );
  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyCt0xZ6Bdq_zFnVC4s61rHp9plRk-SiJn4',
    appId: '1:644741916046:ios:ad40a101dc8ca2337730df',
    messagingSenderId: '644741916046',
    projectId: 'bookstore-a9be8',
    storageBucket: 'bookstore-a9be8.firebasestorage.app',
    iosClientId: '644741916046-lfc14rbqtmln1096e8uben9k675dvvoe.apps.googleusercontent.com',
    iosBundleId: 'com.paperandink.bookStore',
  );
}
