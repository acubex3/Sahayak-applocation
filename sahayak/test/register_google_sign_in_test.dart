import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sahayak/core/auth/google_sign_in_service.dart';
import 'package:sahayak/data/providers.dart';
import 'package:sahayak/features/auth/auth_widgets.dart';
import 'package:sahayak/features/auth/register_screen.dart';

class _FakeGoogleSignInService extends GoogleSignInService {
  bool wasCalled = false;

  @override
  Future<String?> signInForIdToken() async {
    wasCalled = true;
    return null;
  }
}

void main() {
  testWidgets('registration Google button starts Google sign-in', (
    tester,
  ) async {
    final googleSignIn = _FakeGoogleSignInService();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          googleSignInServiceProvider.overrideWithValue(googleSignIn),
        ],
        child: const MaterialApp(home: RegisterScreen()),
      ),
    );

    final googleButton = find.descendant(
      of: find.byType(SocialButtons),
      matching: find.byType(InkWell),
    );
    await tester.ensureVisible(googleButton);
    await tester.tap(googleButton);
    await tester.pumpAndSettle();

    expect(googleSignIn.wasCalled, isTrue);
    expect(find.text('Google sign-in is coming soon'), findsNothing);
  });
}
