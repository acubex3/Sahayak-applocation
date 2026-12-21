import 'package:flutter/material.dart';
import '../../domain/live_jobs_models.dart';
import '../theme/live_jobs_theme.dart';
import 'live_jobs_widgets.dart';

Future<void> showInAppRelaySheet(
  BuildContext context, {
  required String personName,
  required String roleLabel,
}) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: LiveJobsColors.cardWhite,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
    builder: (ctx) => Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: LiveJobsColors.borderLight,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Contact $personName ($roleLabel)',
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: LiveJobsColors.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'In-app messaging and masked calling are not available for Live Work yet. Contact details have not been shared.',
            style: TextStyle(fontSize: 13, color: LiveJobsColors.textSecondary),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: LiveJobsPrimaryButton(
              label: 'Close',
              onPressed: () => Navigator.pop(ctx),
            ),
          ),
        ],
      ),
    ),
  );
}

Future<bool?> showAcceptJobConfirmationSheet(
  BuildContext context, {
  required LiveJob job,
}) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: LiveJobsColors.cardWhite,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
    builder: (ctx) => SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: LiveJobsColors.borderLight,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Confirm Work Acceptance',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: LiveJobsColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '${job.title} • ${job.dateRangeLabel}',
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: LiveJobsColors.primaryDarkGreen,
              ),
            ),
            const SizedBox(height: 10),
            LiveJobsInfoBanner(
              icon: Icons.payments_outlined,
              title: 'Direct Client Payment',
              message:
                  'The client listed ₹${job.dailyRateInr}/day. Payment is arranged directly and is not tracked in the app. Confirm the work location with the client before starting.',
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: LiveJobsOutlinedButton(
                    label: 'Go Back',
                    onPressed: () => Navigator.pop(ctx, false),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: LiveJobsPrimaryButton(
                    label: 'Confirm & Accept',
                    onPressed: () => Navigator.pop(ctx, true),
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

Future<String?> showReportBlockSheet(BuildContext context, String targetName) {
  String selectedReason = 'Misleading pay or work details';
  final reasons = [
    'Misleading pay or work details',
    'Unsafe work environment',
    'Abusive or inappropriate behaviour',
    'Spam or duplicate posting',
  ];

  return showModalBottomSheet<String>(
    context: context,
    backgroundColor: LiveJobsColors.cardWhite,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setState) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Report $targetName',
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: LiveJobsColors.textPrimary,
              ),
            ),
            const SizedBox(height: 10),
            ...reasons.map((r) {
              final selected = r == selectedReason;
              return InkWell(
                onTap: () => setState(() => selectedReason = r),
                borderRadius: BorderRadius.circular(10),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Row(
                    children: [
                      Icon(
                        selected
                            ? Icons.radio_button_checked
                            : Icons.radio_button_off,
                        color: selected
                            ? LiveJobsColors.primaryDarkGreen
                            : LiveJobsColors.textMuted,
                        size: 20,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(r, style: const TextStyle(fontSize: 13.5)),
                      ),
                    ],
                  ),
                ),
              );
            }),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: LiveJobsPrimaryButton(
                label: 'Submit Safety Report',
                onPressed: () => Navigator.pop(ctx, selectedReason),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

Future<bool?> showCancelJobDialog(BuildContext context, String jobTitle) {
  return showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: LiveJobsColors.cardWhite,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      title: const Text(
        'Cancel Posted Work?',
        style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
      ),
      content: Text(
        'Are you sure you want to cancel "$jobTitle"? Accepted workers will be notified immediately.',
        style: const TextStyle(
          fontSize: 13.5,
          color: LiveJobsColors.textSecondary,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text(
            'Keep Work',
            style: TextStyle(color: LiveJobsColors.textSecondary),
          ),
        ),
        ElevatedButton(
          onPressed: () => Navigator.pop(ctx, true),
          style: ElevatedButton.styleFrom(
            backgroundColor: LiveJobsColors.statusDueText,
            foregroundColor: Colors.white,
            shape: const StadiumBorder(),
          ),
          child: const Text('Cancel Work'),
        ),
      ],
    ),
  );
}
