import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

class PhoneAuthSession {
  PhoneAuthSession({
    required this.verificationId,
    this.resendToken,
    this.confirmationResult,
  });

  final String verificationId;
  final int? resendToken;
  final ConfirmationResult? confirmationResult;
}

class PhoneAuthService {
  PhoneAuthService(this._auth);

  final FirebaseAuth _auth;

  Future<PhoneAuthSession> startPhoneVerification(String phoneNumber) async {
    final completer = Completer<PhoneAuthSession>();

    if (kIsWeb) {
      final confirmation = await _auth.signInWithPhoneNumber(phoneNumber);
      return PhoneAuthSession(
        verificationId: confirmation.verificationId,
        confirmationResult: confirmation,
      );
    }

    await _auth.verifyPhoneNumber(
      phoneNumber: phoneNumber,
      timeout: const Duration(seconds: 60),
      verificationCompleted: (credential) async {
        await _auth.signInWithCredential(credential);
        final user = _auth.currentUser;
        if (!completer.isCompleted && user != null) {
          completer.complete(
            PhoneAuthSession(verificationId: credential.verificationId ?? ''),
          );
        }
      },
      verificationFailed: (exception) {
        if (!completer.isCompleted) {
          completer.completeError(exception);
        }
      },
      codeSent: (verificationId, resendToken) {
        if (!completer.isCompleted) {
          completer.complete(
            PhoneAuthSession(
              verificationId: verificationId,
              resendToken: resendToken,
            ),
          );
        }
      },
      codeAutoRetrievalTimeout: (verificationId) {
        if (!completer.isCompleted) {
          completer.complete(
            PhoneAuthSession(verificationId: verificationId),
          );
        }
      },
    );

    return completer.future;
  }

  Future<UserCredential> confirmOtp({
    required PhoneAuthSession session,
    required String smsCode,
  }) async {
    if (kIsWeb && session.confirmationResult != null) {
      return session.confirmationResult!.confirm(smsCode);
    }

    final credential = PhoneAuthProvider.credential(
      verificationId: session.verificationId,
      smsCode: smsCode,
    );
    return _auth.signInWithCredential(credential);
  }

  Future<String> getIdToken({bool forceRefresh = false}) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw FirebaseAuthException(code: 'NO_USER', message: 'User not logged in');
    }
    final token = await user.getIdToken(forceRefresh);
    if (token == null) {
      throw FirebaseAuthException(
        code: 'TOKEN_UNAVAILABLE',
        message: 'Could not retrieve authentication token',
      );
    }
    return token;
  }

  Future<void> signOut() async {
    await _auth.signOut();
  }
}
