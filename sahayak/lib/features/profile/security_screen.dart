import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/widgets/app_dialogs.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/scroll_page.dart';
import '../../core/services/app_info_service.dart';
import '../../core/validators/validators.dart';
import '../../data/providers.dart';

class SecurityScreen extends ConsumerStatefulWidget {
  const SecurityScreen({super.key});

  @override
  ConsumerState<SecurityScreen> createState() => _SecurityScreenState();
}

class _SecurityScreenState extends ConsumerState<SecurityScreen> {
  bool _twoFactor = true;
  bool _location = true;

  Widget _check(bool on) => Icon(
    on ? Icons.check_circle : Icons.radio_button_unchecked,
    size: 22,
    color: on ? AppColors.primary : AppColors.muted,
  );


  Future<void> _changePassword() async {
    final formKey = GlobalKey<FormState>();
    final currentPw = TextEditingController();
    final newPw = TextEditingController();
    final confirmPw = TextEditingController();

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final strength = Validators.passwordStrength(newPw.text);
          final strengthLabel = switch (strength) {
            PasswordStrength.weak => 'Weak',
            PasswordStrength.fair => 'Fair',
            PasswordStrength.good => 'Good',
            PasswordStrength.strong => 'Strong',
          };
          final strengthColor = switch (strength) {
            PasswordStrength.weak => AppColors.error,
            PasswordStrength.fair => AppColors.accent,
            PasswordStrength.good => AppColors.info,
            PasswordStrength.strong => AppColors.success,
          };
          return Dialog(
            backgroundColor: Colors.white,
            surfaceTintColor: Colors.transparent,
            insetPadding: const EdgeInsets.all(20),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.lg),
            ),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Change Password', style: AppText.h2),
                    const SizedBox(height: 4),
                    const Text(
                      'Minimum 8 characters with letters and numbers.',
                      style: AppText.caption,
                    ),
                    const SizedBox(height: 12),
                    PasswordField(
                      hint: 'Current password',
                      controller: currentPw,
                      validator: (v) =>
                          Validators.required(v, 'Current password'),
                    ),
                    const SizedBox(height: 10),
                    PasswordField(
                      hint: 'New password (min 8 chars)',
                      controller: newPw,
                      onChanged: (_) => setDialogState(() {}),
                      validator: Validators.password,
                    ),
                    if (newPw.text.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        'Strength: $strengthLabel',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: strengthColor,
                        ),
                      ),
                    ],
                    const SizedBox(height: 10),
                    PasswordField(
                      hint: 'Confirm new password',
                      controller: confirmPw,
                      validator: Validators.confirmPassword(() => newPw.text),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: AppButton(
                            label: 'Cancel',
                            variant: AppButtonVariant.outline,
                            onPressed: () => Navigator.pop(ctx, false),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: AppButton(
                            label: 'Update',
                            onPressed: () {
                              if (formKey.currentState!.validate()) {
                                Navigator.pop(ctx, true);
                              }
                            },
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
    currentPw.dispose();
    newPw.dispose();
    confirmPw.dispose();
    if (ok == true && mounted) {
      await showSuccessDialog(
        context,
        title: 'Password Updated',
        message: 'Your password has been updated securely.',
      );
    }
  }

  Future<void> _deleteAccount() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => const _DeleteAccountDialog(),
    );
    if (confirmed != true || !mounted) return;
    // Mock request. The backend must queue the deletion, revoke sessions and
    // apply the data-retention policy (see docs/BACKEND_REQUIREMENTS.md).
    await Future<void>.delayed(const Duration(milliseconds: 500));
    if (!mounted) return;
    await showSuccessDialog(
      context,
      title: 'Deletion requested',
      message: 'We received your request. Your account will be removed after processing. You have been signed out.',
    );
    if (!mounted) return;
    ref.read(sessionProvider.notifier).signOut();
    context.go('/g/home');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ScrollPage(
        children: [
          const PageHeader(title: 'Security & Privacy'),
          const SectionHeader('Security'),
          MenuCard(
            children: [
              MenuRow(
                icon: Icons.lock_outline,
                title: 'Change Password',
                subtitle: 'Update your account password',
                onTap: _changePassword,
              ),
              MenuRow(
                icon: Icons.verified_user_outlined,
                title: 'Two-Factor OTP',
                subtitle: 'Require SMS code on new sign-ins',
                trailing: _check(_twoFactor),
                onTap: () => setState(() => _twoFactor = !_twoFactor),
              ),
              MenuRow(
                icon: Icons.my_location,
                title: 'Location Access',
                subtitle: 'Match nearby Sahayaks accurately',
                trailing: _check(_location),
                showDivider: false,
                onTap: () => setState(() => _location = !_location),
              ),
            ],
          ),
          const SectionHeader('Legal & Policies'),
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(AppRadius.lg),
              border: Border.all(color: AppColors.border),
            ),
            clipBehavior: Clip.antiAlias,
            child: Theme(
              data: Theme.of(context)
                  .copyWith(dividerColor: Colors.transparent),
              child: Column(
                children: [
                  MenuRow(
                    icon: Icons.policy_outlined,
                    title: 'Privacy, Terms & Policies',
                    subtitle: 'Privacy, Terms, Location, Payment, Refund & Commission',
                    showDivider: false,
                    onTap: () => context.push('/legal'),
                  ),
                ],
              ),
            ),
          ),
          // Deliberately low-key: lives under Account Settings, not on Profile.
          const SectionHeader('Account Settings'),
          MenuCard(
            children: [
              MenuRow(
                icon: Icons.person_remove_outlined,
                title: 'Delete Account',
                subtitle: 'Request permanent removal of your account',
                showDivider: false,
                onTap: _deleteAccount,
              ),
            ],
          ),
          const SizedBox(height: 16),
          Consumer(
            builder: (context, ref, _) {
              final v = ref.watch(appVersionProvider).valueOrNull;
              return Center(
                child: Text(
                  v?.formatted ?? 'Version 1.0.0 (Build 1)',
                  style: AppText.caption,
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _DeleteAccountDialog extends StatefulWidget {
  const _DeleteAccountDialog();

  @override
  State<_DeleteAccountDialog> createState() => _DeleteAccountDialogState();
}

class _DeleteAccountDialogState extends State<_DeleteAccountDialog> {
  final _controller = TextEditingController();
  bool _understood = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  bool get _ready => _understood && _controller.text.trim() == 'DELETE';

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(24),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.warning_amber_rounded, color: AppColors.error),
                SizedBox(width: 8),
                Text(
                  'Delete your account?',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                ),
              ],
            ),
            const SizedBox(height: 10),
            const Text(
              'This will permanently remove your profile, saved addresses and booking history. You will lose access to active bookings. This cannot be undone.\n\nSome records may be kept where the law requires it.',
              style: AppText.body,
            ),
            const SizedBox(height: 12),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              activeColor: AppColors.error,
              value: _understood,
              onChanged: (v) => setState(() => _understood = v ?? false),
              title: const Text(
                'I understand this is permanent',
                style: TextStyle(fontSize: 12),
              ),
            ),
            const SizedBox(height: 6),
            AppTextField(
              hint: 'Type DELETE to confirm',
              controller: _controller,
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: AppButton(
                    label: 'Cancel',
                    variant: AppButtonVariant.tonal,
                    onPressed: () => Navigator.of(context).pop(false),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Opacity(
                    opacity: _ready ? 1 : 0.4,
                    child: SizedBox(
                      height: 44,
                      child: Material(
                        color: AppColors.error,
                        shape: const StadiumBorder(),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: _ready
                              ? () => Navigator.of(context).pop(true)
                              : null,
                          child: const Center(
                            child: Text(
                              'Delete',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

