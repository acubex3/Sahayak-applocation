import 'package:flutter/material.dart' hide Text;
import 'package:sahayak/core/l10n/l10n.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/common.dart';
import '../../data/free_quota.dart';
import '../../data/models.dart';

/// Asks for an optional decline reason. Returns null when cancelled,
/// otherwise the (possibly empty) reason.
Future<String?> showDeclineDialog(BuildContext context) {
  final controller = TextEditingController();
  return showDialog<String>(
    context: context,
    builder: (ctx) => Dialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(24),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Decline this request?',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              const Text(
                'The customer will be told and can choose another Sahayak.',
                style: AppText.body,
              ),
              const SizedBox(height: 12),
              AppTextField(
                hint: 'Reason (optional)',
                controller: controller,
                maxLines: 2,
                fill: AppColors.panel,
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: AppButton(
                      label: 'Keep',
                      variant: AppButtonVariant.tonal,
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: AppButton(
                      label: 'Decline',
                      onPressed: () =>
                          Navigator.pop(ctx, controller.text.trim()),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Incoming request with Decline / Accept actions.
class RequestCard extends StatelessWidget {
  const RequestCard({
    super.key,
    required this.booking,
    required this.onAccept,
    required this.onDecline,
    required this.onOpen,
  });
  final Booking booking;
  final VoidCallback onAccept;
  final VoidCallback onDecline;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final b = booking;
    return SoftCard(
      borderColor: b.urgent ? AppColors.primary : AppColors.border,
      padding: const EdgeInsets.all(14),
      onTap: onOpen,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              b.urgent
                  ? const Tag(
                      'Urgent',
                      bg: AppColors.errorBg,
                      fg: AppColors.error,
                      icon: Icons.bolt,
                    )
                  : Tag(formatWhen(b.scheduledAt), bg: AppColors.chip),
              const Spacer(),
              Text(rupees(b.baseAmount), style: AppText.mono(size: 14)),
            ],
          ),
          const SizedBox(height: 8),
          Text(b.service, style: AppText.title.copyWith(fontSize: 14)),
          const SizedBox(height: 3),
          Text('${b.customerName} · ${b.address}', style: AppText.caption),
          if (b.addressMasked) ...[
            const SizedBox(height: 3),
            const Text(
              'Full address will be visible after you accept',
              style: AppText.caption,
            ),
          ],
          const SizedBox(height: 4),
          Text(
            b.requirements,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppText.body,
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: AppButton(
                  label: 'Decline',
                  variant: AppButtonVariant.outline,
                  onPressed: onDecline,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: AppButton(
                  label: 'Accept',
                  onPressed: onAccept,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

bool sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

/// Shows how many of the Sahayak's commission-free clients are still available.
class FreeClientsCard extends StatelessWidget {
  const FreeClientsCard({super.key, required this.quota});
  final FreeQuota quota;

  @override
  Widget build(BuildContext context) {
    final text = quota.exhausted
        ? 'Your $freeClientLimit free clients are complete. Standard commission now applies.'
        : 'Your first $freeClientLimit completed clients are commission-free. ${quota.remaining} left. '
            'This is separate from booking-access subscriptions.';
    return SoftCard(
      color: AppColors.chip,
      borderColor: null,
      child: Row(
        children: [
          const Icon(Icons.card_giftcard, color: AppColors.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${quota.used} of $freeClientLimit free clients used',
                  style: AppText.title,
                ),
                const SizedBox(height: 2),
                Text(text, style: AppText.caption),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
