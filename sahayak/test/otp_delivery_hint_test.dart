import 'package:flutter/material.dart' as m;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sahayak/core/l10n/l10n.dart';
import 'package:sahayak/core/theme/app_colors.dart';
import 'package:sahayak/core/validators/validators.dart';
import 'package:sahayak/core/widgets/otp_dialog.dart';

const _smsHint =
    'Did not receive the OTP? Please check the Spam or Blocked folder in your Messages app, or check your other messaging apps. Then tap Resend.';
const _emailHint =
    'Did not receive the email? Please check your Spam or Junk folder, then tap Resend.';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('OTP delivery hints are translated for Hindi and Hinglish', () async {
    SharedPreferences.setMockInitialValues({});
    await L10n.instance.set('hi');
    expect(L10n.tr(_smsHint), contains('ओटीपी नहीं मिला'));
    expect(L10n.tr(_emailHint), contains('ईमेल नहीं मिला'));

    await L10n.instance.set('hi-Latn');
    expect(L10n.tr(_smsHint), contains('OTP nahi mila'));
    expect(L10n.tr(_emailHint), contains('Email nahi mila'));

    await L10n.instance.set('en');
  });

  test('mobile confirmation masks all but the last four digits', () {
    expect(Validators.maskIndianMobile('+91 98765 43210'), '••••••3210');
    expect(Validators.maskIndianMobile('not a number'), '••••');
  });

  testWidgets(
      'OTP dialog masks the phone and emphasizes the hint when resend is ready',
      (tester) async {
    await L10n.instance.set('en');
    late m.BuildContext dialogContext;

    await tester.pumpWidget(
      m.MaterialApp(
        theme: m.ThemeData.dark(),
        home: m.Builder(
          builder: (context) {
            dialogContext = context;
            return m.Scaffold(
              body: m.TextButton(
                onPressed: () => showOtpDialog(
                  dialogContext,
                  mobile: '9876543210',
                  onResend: () async {},
                ),
                child: const m.Text('Open OTP'),
              ),
            );
          },
        ),
      ),
    );

    await tester.tap(find.text('Open OTP'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(
      find.text('Enter the 6-digit OTP sent to +91 ••••••3210.'),
      findsOneWidget,
    );
    expect(
      tester.widget<m.TextField>(find.byType(m.TextField)).decoration?.hintText,
      '••••••',
    );
    final hint = find.text(_smsHint);
    expect(hint, findsOneWidget);
    expect(tester.widget<m.Text>(hint).style?.color, AppColors.muted);

    await tester.pump(const Duration(seconds: 30));
    expect(
      tester.widget<m.Text>(hint).style?.color,
      m.ThemeData.dark().colorScheme.onSurface,
    );

    await tester.tap(find.text('Cancel'));
    await tester.pump(const Duration(milliseconds: 300));
  });
}
