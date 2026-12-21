import 'package:flutter/material.dart' hide Text;
import 'package:sahayak/core/l10n/l10n.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../core/validators/validators.dart';
import '../../core/widgets/common.dart';

/// Opens a date picker that only allows dates for users aged [Validators.minimumAge] or older.
Future<DateTime?> pickDateOfBirth(BuildContext context, DateTime? current) {
  final now = DateTime.now();
  final latest = DateTime(
    now.year - Validators.minimumAge,
    now.month,
    now.day,
  );
  return showDatePicker(
    context: context,
    initialDate: current ?? latest,
    firstDate: DateTime(1900),
    lastDate: latest,
    helpText: 'Date of birth',
  );
}

/// Required terms acceptance. Starts unchecked and links to the policy screen.
class TermsCheckbox extends StatelessWidget {
  const TermsCheckbox({
    super.key,
    required this.value,
    required this.onChanged,
    this.showError = false,
  });

  final bool value;
  final ValueChanged<bool> onChanged;
  final bool showError;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 24,
              height: 24,
              child: Checkbox(
                value: value,
                onChanged: (v) => onChanged(v ?? false),
                visualDensity: VisualDensity.compact,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: 3),
                child: Wrap(
                  children: [
                    const Text(
                      'I agree to the ',
                      style: TextStyle(fontSize: 12.5, color: AppColors.text),
                    ),
                    GestureDetector(
                      onTap: () => context.push('/legal'),
                      child: const Text(
                        'Terms & Privacy Policy',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                          decoration: TextDecoration.underline,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        if (showError)
          const Padding(
            padding: EdgeInsets.only(top: 4, left: 32),
            child: Text(
              'Please accept the terms to continue',
              style: TextStyle(fontSize: 11.5, color: AppColors.error),
            ),
          ),
      ],
    );
  }
}

/// Scaffold shared by Login, Create Account, Partner details, Forgot password.
class AuthScaffold extends StatelessWidget {
  const AuthScaffold({
    super.key,
    required this.children,
    this.showLogo = true,
    this.fallback = '/g/home',
  });
  final List<Widget> children;
  final bool showLogo;
  final String fallback;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  AppBackButton(fallback: fallback),
                  if (showLogo) ...[
                    const Spacer(),
                    const SahayakLogo(height: 42),
                    const Spacer(),
                    const SizedBox(width: 38),
                  ] else
                    const Spacer(),
                ],
              ),
              ...children,
            ],
          ),
        ),
      ),
    );
  }
}

class AuthTitle extends StatelessWidget {
  const AuthTitle(this.title, this.subtitle, {super.key});
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          title,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        Text(
          subtitle,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 11.5,
            height: 1.4,
            color: AppColors.muted,
          ),
        ),
      ],
    );
  }
}

class OrDivider extends StatelessWidget {
  const OrDivider({super.key});

  @override
  Widget build(BuildContext context) {
    return const Row(
      children: [
        Expanded(child: Divider(color: AppColors.border)),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 10),
          child: Text(
            'Or Continue With Account',
            style: TextStyle(fontSize: 10.5, color: AppColors.muted),
          ),
        ),
        Expanded(child: Divider(color: AppColors.border)),
      ],
    );
  }
}

/// Google button only (Apple and Facebook were removed from the UI). Real sign-in needs backend + provider
/// setup, so for now they show a "coming soon" message.
class SocialButtons extends StatelessWidget {
  const SocialButtons({super.key, this.onGoogle, this.isLoading = false});

  final VoidCallback? onGoogle;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    Widget btn(Widget icon, String label) => Semantics(
          button: true,
          label: 'Continue with $label',
          child: SizedBox(
            width: 44,
            height: 44,
            child: Material(
              color: Colors.white,
              shape:
                  const CircleBorder(side: BorderSide(color: AppColors.border)),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: isLoading
                    ? null
                    : onGoogle ??
                        () => showComingSoon(context, '$label sign-in'),
                child: Center(
                  child: isLoading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : icon,
                ),
              ),
            ),
          ),
        );

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        btn(
          SvgPicture.asset(
            'assets/images/google_logo.svg',
            width: 22,
            height: 22,
          ),
          'Google',
        ),
      ],
    );
  }
}

/// "Don't have an account? Sign Up here" style footer line.
class SwitchAuthLine extends StatelessWidget {
  const SwitchAuthLine({
    super.key,
    required this.prompt,
    required this.action,
    required this.onTap,
  });
  final String prompt;
  final String action;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          '$prompt ',
          style: const TextStyle(fontSize: 10.5, color: AppColors.muted),
        ),
        GestureDetector(
          onTap: onTap,
          child: Text(
            action,
            style: const TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
              color: AppColors.primary,
            ),
          ),
        ),
      ],
    );
  }
}
