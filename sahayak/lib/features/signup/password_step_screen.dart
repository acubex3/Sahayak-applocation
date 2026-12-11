import 'package:flutter/material.dart' hide Text;
import 'package:sahayak/core/l10n/l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/errors/app_exceptions.dart';
import '../../core/theme/app_colors.dart';
import '../../core/validators/validators.dart';
import '../../core/widgets/common.dart';
import '../../data/providers.dart';
import '../../data/signup.dart';
import 'signup_widgets.dart';

class PasswordStepScreen extends ConsumerStatefulWidget {
  const PasswordStepScreen({super.key});

  @override
  ConsumerState<PasswordStepScreen> createState() => _PasswordStepScreenState();
}

class _PasswordStepScreenState extends ConsumerState<PasswordStepScreen> {
  final _formKey = GlobalKey<FormState>();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _busy = false;
  double _progress = 0;
  String? _error;

  @override
  void dispose() {
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return; // blocks duplicate submissions
    if (!_formKey.currentState!.validate()) return;
    final draft = ref.read(partnerSignupProvider);
    final mobile = draft.normalizedMobile ?? draft.mobile.trim();
    final repo = ref.read(authRepositoryProvider);
    setState(() {
      _busy = true;
      _error = null;
      _progress = 0;
    });
    try {
      await repo.checkMobileAvailable(mobile);
      if (!mounted) return;
      final phoneToken = draft.phoneVerified ? draft.phoneToken : null;
      if (phoneToken == null) {
        throw const AppException(
          'Please go back and verify your mobile number with OTP.',
        );
      }
      if (!mounted) return;
      final result = await ref
          .read(signupRepositoryProvider)
          .registerPartner(
            draft,
            _password.text,
            phoneToken: phoneToken,
            onProgress: (p) {
              if (mounted) setState(() => _progress = p);
            },
          );
      if (!mounted) return;
      _password.clear();
      _confirm.clear();
      ref.read(partnerSignupProvider.notifier).reset();
      context.go('/partner-signup/done', extra: result);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = e is AppException
            ? e.message
            : 'We could not complete your registration. Please try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return SignupScaffold(
      step: 3,
      title: 'Create Password',
      subtitle: 'Choose a strong password (minimum 8 characters with letters and numbers).',
      children: [
        Form(
          key: _formKey,
          child: Column(
            children: [
              PasswordField(
                hint: 'Password (min 8 characters)',
                controller: _password,
                validator: Validators.password,
              ),
              const SizedBox(height: 10),
              PasswordField(
                hint: 'Confirm password',
                controller: _confirm,
                validator: Validators.confirmPassword(() => _password.text),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        const Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.lock_outline, size: 14, color: AppColors.muted),
            SizedBox(width: 6),
            Expanded(
              child: Text(
                'Your password is sent securely and stored encrypted. Never share it with anyone.',
                style: TextStyle(fontSize: 10.5, color: AppColors.muted),
              ),
            ),
          ],
        ),
        if (_busy) ...[
          const SizedBox(height: 16),
          const Text(
            'Uploading your details securely...',
            style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          LinearProgressIndicator(
            value: _progress,
            minHeight: 6,
            borderRadius: BorderRadius.circular(4),
            color: AppColors.primary,
            backgroundColor: AppColors.chip,
          ),
        ],
        if (_error != null) ...[
          const SizedBox(height: 14),
          SoftCard(
            color: AppColors.errorBg,
            borderColor: null,
            child: Column(
              children: [
                Text(
                  _error!,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppColors.error,
                  ),
                ),
                const SizedBox(height: 8),
                AppButton(
                  label: 'Retry',
                  icon: Icons.refresh,
                  variant: AppButtonVariant.outline,
                  onPressed: _submit,
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 18),
        StepButtons(
          onBack: () => context.pop(),
          onContinue: _submit,
          continueLabel: 'Create Account',
          busy: _busy,
        ),
      ],
    );
  }
}
