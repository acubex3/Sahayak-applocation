import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../errors/app_exceptions.dart';
import '../validators/validators.dart';
import '../widgets/otp_dialog.dart';

/// Verifies a mobile number with Firebase Phone Auth (SMS code) and returns a Firebase ID token
/// that the backend checks. Returns null if the user cancels the code dialog.
class PhoneVerification {
  PhoneVerification._();

  static Future<String?> verify(BuildContext context, String mobile) async {
    if (kIsWeb) {
      throw const AppException(
        'Mobile verification is available in the Sahayak Android app.',
      );
    }
    final digits = Validators.normalizeIndianMobile(mobile) ?? mobile.trim();
    final phone = '+91$digits';
    try {
      if (Firebase.apps.isEmpty) await Firebase.initializeApp();
      final auth = FirebaseAuth.instance;
      final state = _State();
      await _send(auth, phone, state);

      final instant = state.instantCredential;
      if (instant != null) return await _idToken(auth, instant);

      String? error;
      while (true) {
        if (!context.mounted) return null;
        final code = await showOtpDialog(
          context,
          mobile: digits,
          onResend: () => _send(auth, phone, state),
          initialError: error,
        );
        if (code == null) return null;
        try {
          return await _idToken(
            auth,
            PhoneAuthProvider.credential(
              verificationId: state.verificationId!,
              smsCode: code,
            ),
          );
        } on FirebaseAuthException catch (e) {
          error = switch (e.code) {
            'invalid-verification-code' => 'Incorrect OTP. Please try again.',
            'session-expired' ||
            'code-expired' => 'This OTP has expired. Tap Resend OTP.',
            _ => throw _friendly(e),
          };
        }
      }
    } on FirebaseAuthException catch (e) {
      throw _friendly(e);
    } on FirebaseException catch (e) {
      throw AppException(
        'Phone verification is not available right now (${e.code}).',
      );
    } on AppException {
      rethrow;
    } catch (e) {
      throw AppException('Phone verification failed: $e');
    }
  }

  static Future<void> _send(
    FirebaseAuth auth,
    String phone,
    _State state,
  ) async {
    final done = Completer<void>();
    await auth.verifyPhoneNumber(
      phoneNumber: phone,
      forceResendingToken: state.resendToken,
      timeout: const Duration(seconds: 60),
      verificationCompleted: (credential) {
        state.instantCredential = credential;
        if (!done.isCompleted) done.complete();
      },
      verificationFailed: (e) {
        if (!done.isCompleted) done.completeError(_friendly(e));
      },
      codeSent: (id, token) {
        state.verificationId = id;
        state.resendToken = token;
        if (!done.isCompleted) done.complete();
      },
      codeAutoRetrievalTimeout: (id) => state.verificationId ??= id,
    );
    await done.future.timeout(
      const Duration(seconds: 90),
      onTimeout: () => throw const AppException(
        'We could not send the OTP. Check your internet connection and try again.',
      ),
    );
  }

  static Future<String> _idToken(
    FirebaseAuth auth,
    PhoneAuthCredential credential,
  ) async {
    final result = await auth.signInWithCredential(credential);
    final token = await result.user?.getIdToken(true);
    // The app has its own session; Firebase is only used to prove the number.
    await auth.signOut();
    if (token == null) {
      throw const AppException('Phone verification failed. Please try again.');
    }
    return token;
  }

  static AppException _friendly(FirebaseAuthException e) {
    final message = switch (e.code) {
      'invalid-phone-number' => 'Enter a valid mobile number.',
      'too-many-requests' =>
        'Too many attempts. Please wait a while and try again.',
      'quota-exceeded' =>
        'SMS limit reached for now. Please try again later.',
      'network-request-failed' =>
        'Could not connect. Please check your internet and try again.',
      'app-not-authorized' ||
      'missing-client-identifier' ||
      'invalid-app-credential' =>
        'This app build is not authorised for phone verification yet.',
      _ => 'Could not verify your number (${e.code}). Please try again.',
    };
    return AppException(message);
  }
}

class _State {
  String? verificationId;
  int? resendToken;
  PhoneAuthCredential? instantCredential;
}
