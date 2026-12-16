import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sahayak/core/errors/app_exceptions.dart';
import 'package:sahayak/core/services/phone_verification.dart';
import 'package:sahayak/core/widgets/phone_verify_field.dart';

void main() {
  testWidgets('shows challenge progress and reveals OTP as soon as sent',
      (tester) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    final sendResult = Completer<String?>();
    String? verifiedToken;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PhoneVerifyField(
            controller: controller,
            onChanged: (token, _) => verifiedToken = token,
            sessionFactory: (_) => _FakeSession(
              sendAction: () => sendResult.future,
              confirmAction: (_) async => 'firebase-token',
            ),
          ),
        ),
      ),
    );

    await tester.enterText(find.byType(TextFormField), '9876543210');
    await tester.tap(find.text('Verify'));
    await tester.pump();

    expect(find.text('Sending...'), findsOneWidget);
    expect(find.textContaining('If a security check appears'), findsOneWidget);
    expect(find.text('Enter 6-digit OTP'), findsNothing);

    sendResult.complete(null);
    await tester.pump();
    expect(find.text('Enter 6-digit OTP'), findsOneWidget);

    await tester.enterText(
      find.byWidgetPredicate(
        (widget) =>
            widget is TextField &&
            widget.decoration?.hintText == 'Enter 6-digit OTP',
      ),
      '123456',
    );
    await tester.tap(find.text('Confirm'));
    await tester.pump();
    expect(find.text('Mobile number verified'), findsOneWidget);
    expect(verifiedToken, 'firebase-token');
  });

  testWidgets('shows a friendly failure and allows a safe retry',
      (tester) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    var attempts = 0;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PhoneVerifyField(
            controller: controller,
            onChanged: (_, __) {},
            sessionFactory: (_) {
              attempts++;
              return _FakeSession(
                sendAction: () async {
                  if (attempts == 1) {
                    throw const AppException(
                      'We could not complete the security check. Please try again.',
                    );
                  }
                  return null;
                },
                confirmAction: (_) async => 'firebase-token',
              );
            },
          ),
        ),
      ),
    );

    await tester.enterText(find.byType(TextFormField), '9876543210');
    await tester.tap(find.text('Verify'));
    await tester.pump();
    expect(
      find.text('We could not complete the security check. Please try again.'),
      findsOneWidget,
    );
    expect(find.text('Try phone verification again'), findsOneWidget);

    await tester.tap(find.text('Try phone verification again'));
    await tester.pump();
    expect(attempts, 2);
    expect(find.text('Enter 6-digit OTP'), findsOneWidget);
  });

  testWidgets('discards a late send result if the phone number changes',
      (tester) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    final sendResult = Completer<String?>();

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PhoneVerifyField(
            controller: controller,
            onChanged: (_, __) {},
            sessionFactory: (_) => _FakeSession(
              sendAction: () => sendResult.future,
              confirmAction: (_) async => 'firebase-token',
            ),
          ),
        ),
      ),
    );

    await tester.enterText(find.byType(TextFormField), '9876543210');
    await tester.tap(find.text('Verify'));
    await tester.pump();
    await tester.enterText(find.byType(TextFormField), '9876543211');
    sendResult.complete(null);
    await tester.pump();

    expect(find.text('Enter 6-digit OTP'), findsNothing);
    expect(find.text('Verify'), findsOneWidget);
  });
}

class _FakeSession implements PhoneOtpVerificationSession {
  _FakeSession({required this.sendAction, required this.confirmAction});

  final Future<String?> Function() sendAction;
  final Future<String> Function(String code) confirmAction;

  @override
  Future<String?> send() => sendAction();

  @override
  Future<String> confirm(String code) => confirmAction(code);
}
