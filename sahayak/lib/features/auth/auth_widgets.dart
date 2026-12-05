import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/widgets/common.dart';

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
  const SocialButtons({super.key});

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
          shape: const CircleBorder(side: BorderSide(color: AppColors.border)),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => showComingSoon(context, '$label sign-in'),
            child: Center(child: icon),
          ),
        ),
      ),
    );

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        btn(
          const Text(
            'G',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: Color(0xFFDB4437),
            ),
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
