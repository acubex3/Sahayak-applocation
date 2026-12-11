import 'package:flutter/material.dart' hide Text;
import 'package:sahayak/core/l10n/l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/scroll_page.dart';
import '../../data/app_data_providers.dart';
import '../../data/models.dart';

class WorkingHoursScreen extends ConsumerWidget {
  const WorkingHoursScreen({super.key});

  static const _dayNames = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];

  String _fmt(int h, int m) =>
      formatTime(DateTime(2000, 1, 1, h, m));

  Future<void> _pickTime(
    BuildContext context,
    int hour,
    int minute,
    void Function(int h, int m) onPicked,
  ) async {
    final res = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: hour, minute: minute),
    );
    if (res != null) onPicked(res.hour, res.minute);
  }

  Future<void> _addHolidayOrBlock(BuildContext context, WidgetRef ref) async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: now.add(const Duration(days: 1)),
      firstDate: now,
      lastDate: now.add(const Duration(days: 180)),
    );
    if (date == null || !context.mounted) return;

    var fullDay = true;
    var start = const TimeOfDay(hour: 10, minute: 0);
    var end = const TimeOfDay(hour: 12, minute: 0);
    final reason = TextEditingController();

    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              18,
              20,
              MediaQuery.of(ctx).viewInsets.bottom + 18,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Block Date / Time · ${date.day}/${date.month}/${date.year}',
                  style: AppText.h2,
                ),
                const SizedBox(height: 10),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  title: const Text(
                    'Full day holiday / leave',
                    style: AppText.title,
                  ),
                  value: fullDay,
                  activeThumbColor: AppColors.primary,
                  onChanged: (v) => setModalState(() => fullDay = v),
                ),
                if (!fullDay) ...[
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () async {
                            final picked = await showTimePicker(
                              context: ctx,
                              initialTime: start,
                            );
                            if (picked != null) {
                              setModalState(() => start = picked);
                            }
                          },
                          child: Text('From ${_fmt(start.hour, start.minute)}'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () async {
                            final picked = await showTimePicker(
                              context: ctx,
                              initialTime: end,
                            );
                            if (picked != null) {
                              setModalState(() => end = picked);
                            }
                          },
                          child: Text('To ${_fmt(end.hour, end.minute)}'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                ],
                AppTextField(
                  hint: 'Reason (optional, e.g. Personal leave)',
                  controller: reason,
                ),
                const SizedBox(height: 14),
                AppButton(
                  label: 'Save Block',
                  onPressed: () => Navigator.pop(ctx, true),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    if (confirmed == true) {
      ref.read(blockedSlotsProvider.notifier).addBlock(
        BlockedSlot(
          id: 'blk_${DateTime.now().microsecondsSinceEpoch}',
          date: date,
          startHour: fullDay ? null : start.hour,
          startMinute: fullDay ? null : start.minute,
          endHour: fullDay ? null : end.hour,
          endMinute: fullDay ? null : end.minute,
          reason: reason.text.trim().isEmpty
              ? (fullDay ? 'Holiday / Leave' : 'Blocked slot')
              : reason.text.trim(),
        ),
      );
      if (context.mounted) {
        showToast(context, 'Availability updated.');
      }
    }
    reason.dispose();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final days = ref.watch(workingHoursProvider);
    final blocks = ref.watch(blockedSlotsProvider);
    final notifier = ref.read(workingHoursProvider.notifier);

    return Scaffold(
      body: ScrollPage(
        children: [
          const PageHeader(
            title: 'Working Hours & Availability',
            subtitle: 'Timezone: IST (Asia/Kolkata) · 15 min buffer',
          ),
          const SizedBox(height: 12),
          const SectionHeader('Weekly Schedule'),
          for (final d in days)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: SoftCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            _dayNames[d.weekday - 1],
                            style: AppText.title.copyWith(fontSize: 14),
                          ),
                        ),
                        Switch.adaptive(
                          value: d.isWorking,
                          activeThumbColor: AppColors.primary,
                          onChanged: (v) =>
                              notifier.updateDay(d.copyWith(isWorking: v)),
                        ),
                      ],
                    ),
                    if (!d.isWorking)
                      const Text('Marked as Unavailable', style: AppText.caption)
                    else ...[
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _TimeChip(
                            label:
                                'Start: ${_fmt(d.startHour, d.startMinute)}',
                            onTap: () => _pickTime(
                              context,
                              d.startHour,
                              d.startMinute,
                              (h, m) => notifier.updateDay(
                                d.copyWith(startHour: h, startMinute: m),
                              ),
                            ),
                          ),
                          _TimeChip(
                            label: 'End: ${_fmt(d.endHour, d.endMinute)}',
                            onTap: () => _pickTime(
                              context,
                              d.endHour,
                              d.endMinute,
                              (h, m) => notifier.updateDay(
                                d.copyWith(endHour: h, endMinute: m),
                              ),
                            ),
                          ),
                          if (d.hasBreak)
                            _TimeChip(
                              label:
                                  'Break: ${_fmt(d.breakStartHour!, d.breakStartMinute!)} - ${_fmt(d.breakEndHour!, d.breakEndMinute!)}',
                              onTap: () => notifier.updateDay(
                                d.copyWith(clearBreak: true),
                              ),
                            )
                          else
                            _TimeChip(
                              label: '+ Add Break',
                              onTap: () => notifier.updateDay(
                                d.copyWith(
                                  breakStartHour: 13,
                                  breakStartMinute: 0,
                                  breakEndHour: 14,
                                  breakEndMinute: 0,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
          SectionHeader(
            'Holidays & Blocked Slots',
            action: '+ Add Leave / Block',
            onAction: () => _addHolidayOrBlock(context, ref),
          ),
          if (blocks.isEmpty)
            const SoftCard(
              child: Text(
                'No upcoming holidays or blocked time slots configured.',
                style: AppText.caption,
              ),
            )
          else
            for (final b in blocks)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: SoftCard(
                  child: Row(
                    children: [
                      const Icon(
                        Icons.event_busy,
                        color: AppColors.error,
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${b.date.day}/${b.date.month}/${b.date.year} · ${b.isFullDay ? 'Full Day' : '${_fmt(b.startHour!, b.startMinute ?? 0)} - ${_fmt(b.endHour!, b.endMinute ?? 0)}'}',
                              style: AppText.title,
                            ),
                            Text(b.reason, style: AppText.caption),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete_outline, size: 18),
                        onPressed: () => ref
                            .read(blockedSlotsProvider.notifier)
                            .removeBlock(b.id),
                      ),
                    ],
                  ),
                ),
              ),
        ],
      ),
    );
  }
}

class _TimeChip extends StatelessWidget {
  const _TimeChip({required this.label, required this.onTap});
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: AppColors.chip,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: const TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            color: AppColors.primary,
          ),
        ),
      ),
    );
  }
}
