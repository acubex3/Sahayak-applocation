import 'package:flutter/material.dart' hide Text;
import 'package:sahayak/core/l10n/l10n.dart';
import 'package:go_router/go_router.dart';

import '../theme/app_colors.dart';
import '../theme/app_tokens.dart';
import 'common.dart';

/// Shown when a guest tries something that needs an account.
/// Browsing never triggers it.
Future<void> showAuthPrompt(
  BuildContext context, {
  String message = 'Sign in or create an account to continue.',
}) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: const BoxDecoration(
                color: AppColors.chip,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.lock_outline, color: AppColors.primary),
            ),
            const SizedBox(height: 12),
            const Text('Sign in to continue', style: AppText.h2),
            const SizedBox(height: 6),
            Text(message, style: AppText.body, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: AppButton(
                    label: 'Sign In',
                    height: 46,
                    onPressed: () {
                      Navigator.pop(ctx);
                      context.push('/login');
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: AppButton(
                    label: 'Register',
                    variant: AppButtonVariant.outline,
                    height: 46,
                    onPressed: () {
                      Navigator.pop(ctx);
                      context.push('/register');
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
}
