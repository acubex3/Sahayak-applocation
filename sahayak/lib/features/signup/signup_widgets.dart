import 'package:flutter/material.dart' hide Text;
import 'package:sahayak/core/l10n/l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_dialogs.dart';
import '../../core/widgets/common.dart';
import '../../data/signup.dart';

/// Shared frame for the three Sahayak signup pages:
/// back button, "Step X of 3" progress and a scrolling form body.
class SignupScaffold extends ConsumerWidget {
  const SignupScaffold({
    super.key,
    required this.step,
    required this.title,
    required this.subtitle,
    required this.children,
    this.confirmLeave = false,
  });

  final int step;
  final String title;
  final String subtitle;
  final List<Widget> children;

  /// Ask before leaving (used on step 1, where leaving discards the draft).
  final bool confirmLeave;

  Future<void> _leave(BuildContext context, WidgetRef ref) async {
    if (confirmLeave && !ref.read(partnerSignupProvider).isEmpty) {
      final ok = await showConfirmDialog(
        context,
        title: 'Discard registration?',
        message: 'The details you entered will be lost.',
        confirmLabel: 'Discard',
        destructive: true,
      );
      if (!ok) return;
      ref.read(partnerSignupProvider.notifier).reset();
    }
    if (context.mounted) {
      if (confirmLeave) {
        context.go('/register');
        return;
      }
      context.canPop() ? context.pop() : context.go('/register');
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return PopScope(
      canPop: !confirmLeave,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leave(context, ref);
      },
      child: Scaffold(
        body: SafeArea(
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    CircleIconButton(
                      icon: Icons.chevron_left,
                      semanticLabel: 'Back',
                      onTap: () => _leave(context, ref),
                    ),
                    const Spacer(),
                    const SahayakLogo(height: 38),
                    const Spacer(),
                    const SizedBox(width: 38),
                  ],
                ),
                const SizedBox(height: 14),
                StepProgress(step: step, total: 3),
                const SizedBox(height: 16),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  subtitle,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 11.5,
                    height: 1.4,
                    color: AppColors.muted,
                  ),
                ),
                const SizedBox(height: 18),
                ...children,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class StepProgress extends StatelessWidget {
  const StepProgress({super.key, required this.step, required this.total});
  final int step;
  final int total;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Step $step of $total',
      child: Column(
        children: [
          Row(
            children: [
              for (var i = 1; i <= total; i++) ...[
                Expanded(
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    height: 5,
                    decoration: BoxDecoration(
                      color: i <= step ? AppColors.primary : AppColors.chip,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                if (i < total) const SizedBox(width: 6),
              ],
            ],
          ),
          const SizedBox(height: 8),
          Tag(
            'Step $step of $total · Sahayak',
            bg: AppColors.infoBg,
            fg: AppColors.info,
            icon: Icons.shield_outlined,
          ),
        ],
      ),
    );
  }
}

/// Two-button row: Back (outline) + Continue.
class StepButtons extends StatelessWidget {
  const StepButtons({
    super.key,
    required this.onBack,
    required this.onContinue,
    this.continueLabel = 'Continue',
    this.busy = false,
  });
  final VoidCallback? onBack;
  final VoidCallback? onContinue;
  final String continueLabel;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        if (onBack != null) ...[
          Expanded(
            child: AppButton(
              label: 'Back',
              variant: AppButtonVariant.outline,
              height: 46,
              onPressed: busy ? null : onBack,
            ),
          ),
          const SizedBox(width: 10),
        ],
        Expanded(
          flex: 2,
          child: AppButton(
            label: busy ? 'Please wait...' : continueLabel,
            height: 46,
            onPressed: busy ? null : onContinue,
          ),
        ),
      ],
    );
  }
}
