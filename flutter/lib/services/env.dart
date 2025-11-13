import 'package:flutter_dotenv/flutter_dotenv.dart';

class Env {
  static const _envFile = '.env';

  static Future<void> load() async {
    await dotenv.load(fileName: _envFile);
  }

  static String get firebaseApiKey => dotenv.env['FIREBASE_API_KEY'] ?? '';
  static String get firebaseAppId => dotenv.env['FIREBASE_APP_ID'] ?? '';
  static String get firebaseMessagingSenderId =>
      dotenv.env['FIREBASE_MESSAGING_SENDER_ID'] ?? '';
  static String get firebaseProjectId => dotenv.env['FIREBASE_PROJECT_ID'] ?? '';
  static String get firebaseStorageBucket =>
      dotenv.env['FIREBASE_STORAGE_BUCKET'] ?? '';
  static String get firebaseAuthDomain =>
      dotenv.env['FIREBASE_AUTH_DOMAIN'] ?? '';
  static String get firebaseMeasurementId =>
      dotenv.env['FIREBASE_MEASUREMENT_ID'] ?? '';

  static String get backendBaseUrl =>
      dotenv.env['BACKEND_BASE_URL'] ?? 'https://localhost:8080';
  static String get mpesaCallbackUrl =>
      dotenv.env['MPESA_CALLBACK_URL'] ?? '';
}
