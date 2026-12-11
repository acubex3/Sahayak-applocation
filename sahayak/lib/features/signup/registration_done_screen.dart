import 'package:flutter/material.dart' hide Text;
import 'package:sahayak/core/l10n/l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../core/errors/app_exceptions.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/widgets/common.dart';
import '../../data/app_data_providers.dart';
import '../../data/providers.dart';
import '../../data/signup.dart';

/// Success screen. What happens next depends on the account status returned
/// by the backend (active / pending admin approval / OTP required).
class RegistrationDoneScreen extends ConsumerWidget {
  const RegistrationDoneScreen({super.key, this.result});
  final RegistrationResult? result;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = result?.status ?? RegistrationStatus.pendingApproval;
    final (icon, title, message) = switch (status) {
      RegistrationStatus.active => (
        Icons.check_circle,
        'You are all set!',
        'Your Sahayak account is active. You can start receiving requests.',
      ),
      RegistrationStatus.otpRequired => (
        Icons.sms_outlined,
        'Verify your mobile number',
        'Enter the OTP we sent to finish registration. (OTP verification will be connected with the backend.)',
      ),
      RegistrationStatus.pendingApproval => (
        Icons.hourglass_top,
        'Registration submitted',
        'Your details are being reviewed. Your ID document was not uploaded; please contact support.',
      ),
    };

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 84,
                  height: 84,
                  decoration: const BoxDecoration(
                    color: AppColors.successBg,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, size: 40, color: AppColors.success),
                ),
                const SizedBox(height: 18),
                Text(title, style: AppText.h1, textAlign: TextAlign.center),
                const SizedBox(height: 8),
                Text(message, style: AppText.body, textAlign: TextAlign.center),
                if (result?.photoUploadFailed == true) ...[
                  const SizedBox(height: 10),
                  const Text(
                    'Your account was created, but the photo could not be uploaded. After approval, sign in and add it in your profile.',
                    style: AppText.body,
                    textAlign: TextAlign.center,
                  ),
                ],
                if (result != null) ...[
                  const SizedBox(height: 14),
                  Tag('Reference ${result!.reference}'),
                ],
                const SizedBox(height: 24),
                if (status == RegistrationStatus.active)
                  AppButton(
                    label: 'Go to dashboard',
                    height: 46,
                    onPressed: () async {
                      try {
                        final p = await ref.read(sahayakProfileProvider.future);
                        if (!context.mounted) return;
                        ref
                            .read(sessionProvider.notifier)
                            .signInPartner(id: p.id, name: p.fullName);
                        context.go('/p/home');
                      } on AppException catch (e) {
                        if (context.mounted) showToast(context, e.message);
                      }
                    },
                  )
                else
                  AppButton(
                    label: 'Back to Login',
                    height: 46,
                    onPressed: () => context.go('/login'),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
