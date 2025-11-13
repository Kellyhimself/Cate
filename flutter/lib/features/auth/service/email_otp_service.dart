import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;

class EmailOtpVerificationResult {
  EmailOtpVerificationResult({
    required this.isNewUser,
  });

  final bool isNewUser;
}

class EmailOtpService {
  EmailOtpService({
    required FirebaseAuth auth,
    required String baseUrl,
    http.Client? httpClient,
  })  : _auth = auth,
        _httpClient = httpClient ?? http.Client(),
        _baseUrl = baseUrl.endsWith('/')
            ? baseUrl.substring(0, baseUrl.length - 1)
            : baseUrl;

  final FirebaseAuth _auth;
  final http.Client _httpClient;
  final String _baseUrl;

  Uri _buildUri(String path) {
    final sanitized = path.startsWith('/') ? path : '/$path';
    return Uri.parse('$_baseUrl$sanitized');
  }

  Future<void> requestOtp({
    required String email,
    String? fullName,
  }) async {
    final response = await _httpClient.post(
      _buildUri('/api/v1/auth/email/request-otp'),
      headers: const {'Content-Type': 'application/json'},
      body: jsonEncode({
        'email': email,
        if (fullName != null && fullName.isNotEmpty) 'full_name': fullName,
      }),
    );

    if (response.statusCode >= 400) {
      throw Exception(
        'Failed to request verification code: ${response.body.isNotEmpty ? response.body : response.statusCode}',
      );
    }
  }

  Future<EmailOtpVerificationResult> verifyOtp({
    required String email,
    required String code,
    String? fullName,
  }) async {
    final response = await _httpClient.post(
      _buildUri('/api/v1/auth/email/verify-otp'),
      headers: const {'Content-Type': 'application/json'},
      body: jsonEncode({
        'email': email,
        'code': code,
        if (fullName != null && fullName.isNotEmpty) 'full_name': fullName,
      }),
    );

    if (response.statusCode >= 400) {
      throw Exception(
        'Verification failed: ${response.body.isNotEmpty ? response.body : response.statusCode}',
      );
    }

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    final customToken = decoded['custom_token'] as String?;
    if (customToken == null) {
      throw Exception('Missing authentication token in response.');
    }

    await _auth.signInWithCustomToken(customToken);

    final isNewUser = decoded['is_new_user'] as bool? ?? false;
    return EmailOtpVerificationResult(isNewUser: isNewUser);
  }
}
