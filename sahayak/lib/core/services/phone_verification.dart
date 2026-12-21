import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../errors/app_exceptions.dart';
import '../l10n/l10n.dart';
import '../validators/validators.dart';
import '../widgets/otp_dialog.dart';

/// Verifies a mobile number with Firebase Phone Auth (SMS code) and returns a Firebase ID token
/// that the backend checks. Returns null if the user cancels the code dialog.
class PhoneVerification {
  PhoneVerification._();

  static String firebaseLanguageCodeFor(String appLanguageCode) =>
      switch (appLanguageCode) {
        'hi' || 'hi-Latn' => 'hi',
        'kn' => 'kn',
        _ => 'en',
      };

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
            'code-expired' =>
              'This OTP has expired. Tap Resend OTP.',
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
    await auth.setLanguageCode(
      firebaseLanguageCodeFor(L10n.instance.code),
    );
    state.instantCredential = null;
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
        'The security check did not finish. If a verification prompt is open, complete it, then try again. Check your connection and retry.',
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
      'quota-exceeded' => 'SMS limit reached for now. Please try again later.',
      'network-request-failed' =>
        'Could not connect. Please check your internet and try again.',
      'web-network-request-failed' =>
        'Could not connect. Please check your internet and try again.',
      'captcha-check-failed' =>
        'We could not complete the security check. Please try again.',
      'web-context-cancelled' =>
        'The security check was cancelled. Tap Verify to try again.',
      'app-not-authorized' ||
      'missing-client-identifier' ||
      'invalid-app-credential' =>
        'This app build is not authorised for phone verification yet.',
      _ => 'We could not verify your number. Please try again.',
    };
    return AppException(message);
  }
}

class _State {
  String? verificationId;
  int? resendToken;
  PhoneAuthCredential? instantCredential;
}

/// Inline OTP flow: [send] triggers the SMS, [confirm] exchanges the code for a Firebase ID token.
abstract interface class PhoneOtpVerificationSession {
  Future<String?> send();
  Future<String> confirm(String code);
}

typedef PhoneOtpSessionFactory = PhoneOtpVerificationSession Function(
  String mobile,
);

class PhoneOtpSession implements PhoneOtpVerificationSession {
  PhoneOtpSession(String mobile)
      : _phone =
            '+91${Validators.normalizeIndianMobile(mobile) ?? mobile.trim()}';

  final String _phone;
  final _State _state = _State();

  /// Returns a token straight away when Android verified the SMS automatically, otherwise null.
  @override
  Future<String?> send() async {
    if (kIsWeb) {
      throw const AppException(
        'Mobile verification is available in the Sahayak Android app.',
      );
    }
    try {
      if (Firebase.apps.isEmpty) await Firebase.initializeApp();
      final auth = FirebaseAuth.instance;
      await PhoneVerification._send(auth, _phone, _state);
      final instant = _state.instantCredential;
      if (instant != null) {
        return await PhoneVerification._idToken(auth, instant);
      }
      return null;
    } on FirebaseAuthException catch (e) {
      throw PhoneVerification._friendly(e);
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

  @override
  Future<String> confirm(String code) async {
    final id = _state.verificationId;
    if (id == null) {
      throw const AppException('Please request an OTP first.');
    }
    try {
      return await PhoneVerification._idToken(
        FirebaseAuth.instance,
        PhoneAuthProvider.credential(verificationId: id, smsCode: code),
      );
    } on FirebaseAuthException catch (e) {
      throw switch (e.code) {
        'invalid-verification-code' => const AppException(
            'Incorrect OTP. Please try again.',
          ),
        'session-expired' || 'code-expired' => const AppException(
            'This OTP has expired. Tap Resend OTP.',
          ),
        _ => PhoneVerification._friendly(e),
      };
    } on AppException {
      rethrow;
    } catch (e) {
      throw AppException('Phone verification failed: $e');
    }
  }
}
