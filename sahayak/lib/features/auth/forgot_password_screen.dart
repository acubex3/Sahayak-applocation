import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/validators/validators.dart';
import '../../core/widgets/app_dialogs.dart';
import '../../core/widgets/common.dart';
import 'auth_widgets.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy || !_formKey.currentState!.validate()) return;
    setState(() => _busy = true);
    await Future<void>.delayed(const Duration(milliseconds: 600));
    if (!mounted) return;
    setState(() => _busy = false);
    await showSuccessDialog(
      context,
      title: 'Reset link sent',
      message:
          'If an account exists for ${_email.text.trim()}, a reset link is on its way.',
    );
    if (mounted) context.go('/login');
  }

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      showLogo: false,
      fallback: '/login',
      children: [
        const SizedBox(height: 40),
        const AuthTitle(
          'Forgot Password',
          'Enter your email address to receive a reset link and regain access to your account.',
        ),
        const SizedBox(height: 20),
        Form(
          key: _formKey,
          child: AppTextField(
            hint: 'Email address',
            icon: Icons.mail_outline,
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            validator: Validators.email,
          ),
        ),
        const SizedBox(height: 14),
        AppButton(
          label: _busy ? 'Sending...' : 'Continue',
          onPressed: _busy ? null : _submit,
          height: 46,
        ),
        const SizedBox(height: 14),
        SwitchAuthLine(
          prompt: 'Remember your password?',
          action: 'Sign in here',
          onTap: () => context.go('/login'),
        ),
      ],
    );
  }
}
