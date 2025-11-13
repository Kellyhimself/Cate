import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import 'package:tr_cate_ecd_academy/services/env.dart';

class FirebaseService {
  static Future<void> initialize() async {
    if (Firebase.apps.isNotEmpty) {
      return;
    }

    if (kIsWeb) {
      await Firebase.initializeApp(
        options: FirebaseOptions(
          apiKey: Env.firebaseApiKey,
          appId: Env.firebaseAppId,
          messagingSenderId: Env.firebaseMessagingSenderId,
          projectId: Env.firebaseProjectId,
          storageBucket: Env.firebaseStorageBucket,
          authDomain:
              Env.firebaseAuthDomain.isEmpty ? null : Env.firebaseAuthDomain,
          measurementId:
              Env.firebaseMeasurementId.isEmpty ? null : Env.firebaseMeasurementId,
        ),
      );
    } else {
      await Firebase.initializeApp();
    }
  }
}
