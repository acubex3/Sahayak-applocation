import 'package:flutter/material.dart' hide Text;
import 'package:sahayak/core/l10n/l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/errors/app_exceptions.dart';
import '../../core/services/phone_verification.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/validators/validators.dart';
import '../../core/widgets/app_dialogs.dart';
import '../../core/widgets/common.dart';
import '../../data/providers.dart';
import 'auth_widgets.dart';

class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  ConsumerState<ForgotPasswordScreen> createState() =>
      _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  final _mobileKey = GlobalKey<FormState>();
  final _passwordKey = GlobalKey<FormState>();
  final _mobile = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();

  bool _busy = false;
  String? _error;
  String? _phoneToken;
  String? _suggestion;

  @override
  void dispose() {
    _mobile.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
    } on AppException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Something went wrong. Please try again.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _verifyMobile() async {
    if (!_mobileKey.currentState!.validate()) return;
    await _run(() async {
      final token = await PhoneVerification.verify(context, _mobile.text);
      if (token != null && mounted) setState(() => _phoneToken = token);
    });
  }

  Future<void> _savePassword() async {
    if (!_passwordKey.currentState!.validate()) return;
    await _run(() async {
      await ref
          .read(authRepositoryProvider)
          .resetPassword(phoneToken: _phoneToken!, newPassword: _password.text);
      if (!mounted) return;
      await showSuccessDialog(
        context,
        title: 'Password updated',
        message: 'Your password has been changed. Please sign in with it.',
      );
      if (mounted) context.go('/login');
    });
  }

  void _useSuggestion() {
    final value = _suggestion;
    if (value == null) return;
    setState(() {
      _password.text = value;
      _confirm.text = value;
    });
  }

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      showLogo: false,
      fallback: '/login',
      children: [
        const SizedBox(height: 40),
        ..._phoneToken == null ? _mobileStep() : _passwordStep(),
        if (_busy && _phoneToken == null) ...[
          const SizedBox(height: 8),
          const LinearProgressIndicator(minHeight: 2),
          const Padding(
            padding: EdgeInsets.fromLTRB(14, 8, 14, 0),
            child: Text(
              'Connecting to secure phone verification. If a security check appears, complete it to continue. This can take up to 90 seconds.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 11.5, color: AppColors.muted),
            ),
          ),
        ],
        if (_error != null) ...[
          const SizedBox(height: 10),
          Text(
            _error!,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 12, color: AppColors.error),
          ),
          if (_phoneToken == null)
            TextButton(
              onPressed: _busy ? null : _verifyMobile,
              child: const Text('Try phone verification again'),
            ),
        ],
        const SizedBox(height: 14),
        SwitchAuthLine(
          prompt: 'Remember your password?',
          action: 'Sign in here',
          onTap: () => context.go('/login'),
        ),
      ],
    );
  }

  List<Widget> _mobileStep() => [
        const AuthTitle(
          'Forgot Password?',
          'Enter your registered mobile number. We will send a 6-digit OTP by SMS to verify it.',
        ),
        const SizedBox(height: 20),
        Form(
          key: _mobileKey,
          child: AppTextField(
            hint: 'Registered mobile number',
            icon: Icons.phone_outlined,
            controller: _mobile,
            keyboardType: TextInputType.phone,
            validator: Validators.phone,
            onSubmitted: (_) => _verifyMobile(),
          ),
        ),
        const SizedBox(height: 14),
        AppButton(
          label: _busy ? 'Sending...' : 'Send OTP',
          onPressed: _busy ? null : _verifyMobile,
          isLoading: _busy,
          height: 46,
        ),
      ];

  List<Widget> _passwordStep() {
    final strength = Validators.passwordStrength(_password.text);
    final (label, color) = switch (strength) {
      PasswordStrength.weak => ('Weak', AppColors.error),
      PasswordStrength.fair => ('Fair', AppColors.accent),
      PasswordStrength.good => ('Good', AppColors.info),
      PasswordStrength.strong => ('Strong', AppColors.success),
    };
    return [
      const AuthTitle(
        'Set New Password',
        'Number verified. Choose a new password with at least 6 characters. A mix of letters, numbers and symbols is stronger.',
      ),
      const SizedBox(height: 20),
      Form(
        key: _passwordKey,
        child: Column(
          children: [
            PasswordField(
              hint: 'New password (min 6 characters)',
              controller: _password,
              onChanged: (_) => setState(() {}),
              validator: Validators.resetPassword,
            ),
            if (_password.text.isNotEmpty) ...[
              const SizedBox(height: 6),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Strength: $label',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: color,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 10),
            PasswordField(
              hint: 'Confirm new password',
              controller: _confirm,
              validator: Validators.confirmPassword(() => _password.text),
            ),
          ],
        ),
      ),
      const SizedBox(height: 10),
      if (_suggestion == null)
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () => setState(
              () => _suggestion = Validators.generateStrongPassword(),
            ),
            icon: const Icon(Icons.auto_awesome, size: 16),
            label: const Text('Suggest a strong password'),
          ),
        )
      else
        SoftCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Suggested password', style: AppText.caption),
              const SizedBox(height: 4),
              SelectableText(
                _suggestion!,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1,
                ),
              ),
              Row(
                children: [
                  TextButton(
                    onPressed: _useSuggestion,
                    child: const Text('Use this'),
                  ),
                  TextButton(
                    onPressed: () => setState(
                      () => _suggestion = Validators.generateStrongPassword(),
                    ),
                    child: const Text('Another'),
                  ),
                ],
              ),
              const Text(
                'Note it down or save it in your password manager before using it.',
                style: AppText.caption,
              ),
            ],
          ),
        ),
      const SizedBox(height: 14),
      AppButton(
        label: _busy ? 'Saving...' : 'Update Password',
        onPressed: _busy ? null : _savePassword,
        isLoading: _busy,
        height: 46,
      ),
    ];
  }
}
