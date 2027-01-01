import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../errors/app_exceptions.dart';

import 'web_google_button_stub.dart'
    if (dart.library.js_interop) 'web_google_button.dart';

/// Wraps google_sign_in. The Web client ID is the audience of the ID token,
/// so the auth-service must be configured with the same value.
class GoogleSignInService {
  static const webClientId =
      '918331602240-62rn5d0jrj5lgeb64305sokr57ln86rv.apps.googleusercontent.com';

  Future<void>? _initialization;

  Future<void> _ensureInitialized() {
    return _initialization ??= GoogleSignIn.instance.initialize(
      clientId: kIsWeb ? webClientId : null,
      serverClientId: kIsWeb ? null : webClientId,
    );
  }

  /// Google's own button on web. Null on other platforms.
  Widget? webButton() => buildWebGoogleButton();

  /// Android and desktop: opens the Google account picker and returns the ID token.
  Future<String?> signInForIdToken() async {
    try {
      await _ensureInitialized();
      final account = await GoogleSignIn.instance.authenticate();
      return account.authentication.idToken;
    } on GoogleSignInException catch (error) {
      final detail = error.description?.trim();
      throw AppException(
        detail == null || detail.isEmpty
            ? 'Google sign-in could not open (${error.code}). Check Google account access and try again.'
            : 'Google sign-in failed: $detail (${error.code}).',
      );
    } on Exception catch (error) {
      throw AppException('Google sign-in could not start. $error');
    }
  }

  Future<void> signOut() async {
    await _ensureInitialized();
    await GoogleSignIn.instance.signOut();
  }

  /// Web: the rendered Google button emits sign-in events. Yields one ID token per sign-in.
  Stream<String> webIdTokens() async* {
    await _ensureInitialized();
    await for (final event in GoogleSignIn.instance.authenticationEvents) {
      if (event is GoogleSignInAuthenticationEventSignIn) {
        final token = event.user.authentication.idToken;
        if (token != null) yield token;
      }
    }
  }
}
