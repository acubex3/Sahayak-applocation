import 'package:flutter/material.dart' hide Text;
import 'package:sahayak/core/l10n/l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/scroll_page.dart';
import '../../data/app_data_providers.dart';
import '../../data/models.dart';

class WorkingHoursScreen extends ConsumerStatefulWidget {
  const WorkingHoursScreen({super.key});

  @override
  ConsumerState<WorkingHoursScreen> createState() => _WorkingHoursScreenState();
}

class _WorkingHoursScreenState extends ConsumerState<WorkingHoursScreen> {
  static const _dayNames = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];

  static const _dayShortNames = [
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun'
  ];
  int _selectedWeekday = 1;

  String _fmt(int h, int m) => formatTime(DateTime(2000, 1, 1, h, m));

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

  void _copySelectedDayToAll(
    WorkingHoursDay source,
    List<WorkingHoursDay> days,
    WidgetRef ref,
  ) {
    for (final day in days) {
      ref.read(workingHoursProvider.notifier).updateDay(
            day.copyWith(
              isWorking: source.isWorking,
              startHour: source.startHour,
              startMinute: source.startMinute,
              endHour: source.endHour,
              endMinute: source.endMinute,
              breakStartHour: source.breakStartHour,
              breakStartMinute: source.breakStartMinute,
              breakEndHour: source.breakEndHour,
              breakEndMinute: source.breakEndMinute,
              clearBreak: !source.hasBreak,
              slotDurationMinutes: source.slotDurationMinutes,
              bufferMinutes: source.bufferMinutes,
            ),
          );
    }
    showToast(context, 'Hours copied to all days.');
  }

  @override
  Widget build(BuildContext context) {
    final ref = this.ref;
    final days = ref.watch(workingHoursProvider);
    final blocks = ref.watch(blockedSlotsProvider);
    final selectedDay = days.firstWhere(
      (day) => day.weekday == _selectedWeekday,
      orElse: () => days.first,
    );
    final notifier = ref.read(workingHoursProvider.notifier);

    return Scaffold(
      body: ScrollPage(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: AppColors.bannerGradient,
              borderRadius: BorderRadius.circular(AppRadius.lg),
            ),
            child: Row(
              children: [
                CircleIconButton(
                  icon: Icons.chevron_left,
                  bg: Colors.white,
                  fg: AppColors.primary,
                  semanticLabel: 'Back',
                  onTap: () =>
                      context.canPop() ? context.pop() : context.go('/p/home'),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'SAHAYAK',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      Text(
                        'Working Hours & Availability',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      SizedBox(height: 3),
                      Text(
                        'Manage when customers can book you',
                        style: TextStyle(color: Colors.white70, fontSize: 11),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.event_available_outlined,
                  color: Colors.white,
                  size: 25,
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SoftCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.calendar_month_outlined,
                        color: AppColors.primary),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text('Weekly Schedule', style: AppText.h2),
                    ),
                    TextButton.icon(
                      onPressed: () =>
                          _copySelectedDayToAll(selectedDay, days, ref),
                      icon: const Icon(Icons.content_copy, size: 16),
                      label: const Text('Copy to All'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    for (var index = 0; index < _dayShortNames.length; index++)
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 2),
                          child: _WeekdayChip(
                            label: _dayShortNames[index],
                            working: days[index].isWorking,
                            selected: days[index].weekday == _selectedWeekday,
                            onTap: () => setState(
                              () => _selectedWeekday = days[index].weekday,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.successBg,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              _dayNames[selectedDay.weekday - 1],
                              style: AppText.title.copyWith(fontSize: 16),
                            ),
                          ),
                          Tag(
                            selectedDay.isWorking ? 'Available' : 'Unavailable',
                            bg: selectedDay.isWorking
                                ? AppColors.successBg
                                : AppColors.border,
                            fg: selectedDay.isWorking
                                ? AppColors.success
                                : AppColors.muted,
                          ),
                          Switch.adaptive(
                            value: selectedDay.isWorking,
                            activeThumbColor: AppColors.primary,
                            onChanged: (value) => notifier.updateDay(
                              selectedDay.copyWith(isWorking: value),
                            ),
                          ),
                        ],
                      ),
                      if (selectedDay.isWorking) ...[
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: _ScheduleTimeField(
                                label: 'Start Time',
                                time: _fmt(
                                  selectedDay.startHour,
                                  selectedDay.startMinute,
                                ),
                                onTap: () => _pickTime(
                                  context,
                                  selectedDay.startHour,
                                  selectedDay.startMinute,
                                  (hour, minute) => notifier.updateDay(
                                    selectedDay.copyWith(
                                      startHour: hour,
                                      startMinute: minute,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _ScheduleTimeField(
                                label: 'End Time',
                                time: _fmt(
                                  selectedDay.endHour,
                                  selectedDay.endMinute,
                                ),
                                onTap: () => _pickTime(
                                  context,
                                  selectedDay.endHour,
                                  selectedDay.endMinute,
                                  (hour, minute) => notifier.updateDay(
                                    selectedDay.copyWith(
                                      endHour: hour,
                                      endMinute: minute,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ] else
                        const Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            'Marked as Unavailable',
                            style: AppText.caption,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          SoftCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.coffee_outlined,
                        color: AppColors.primary, size: 24),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Break Time', style: AppText.title),
                          Text('Take a short break during work hours',
                              style: AppText.caption),
                        ],
                      ),
                    ),
                    Switch.adaptive(
                      value: selectedDay.hasBreak,
                      activeThumbColor: AppColors.primary,
                      onChanged: (enabled) => notifier.updateDay(
                        enabled
                            ? selectedDay.copyWith(
                                breakStartHour: 13,
                                breakStartMinute: 0,
                                breakEndHour: 14,
                                breakEndMinute: 0,
                              )
                            : selectedDay.copyWith(clearBreak: true),
                      ),
                    ),
                  ],
                ),
                if (selectedDay.hasBreak) ...[
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: _ScheduleTimeField(
                          label: 'From',
                          time: _fmt(selectedDay.breakStartHour!,
                              selectedDay.breakStartMinute!),
                          onTap: () => _pickTime(
                            context,
                            selectedDay.breakStartHour!,
                            selectedDay.breakStartMinute!,
                            (hour, minute) => notifier.updateDay(
                              selectedDay.copyWith(
                                breakStartHour: hour,
                                breakStartMinute: minute,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _ScheduleTimeField(
                          label: 'To',
                          time: _fmt(selectedDay.breakEndHour!,
                              selectedDay.breakEndMinute!),
                          onTap: () => _pickTime(
                            context,
                            selectedDay.breakEndHour!,
                            selectedDay.breakEndMinute!,
                            (hour, minute) => notifier.updateDay(
                              selectedDay.copyWith(
                                breakEndHour: hour,
                                breakEndMinute: minute,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 10),
          SoftCard(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                const Icon(Icons.timer_outlined, color: AppColors.primary),
                const SizedBox(width: 10),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Booking Buffer', style: AppText.title),
                      Text('Time gap between bookings', style: AppText.caption),
                    ],
                  ),
                ),
                Tag('${selectedDay.bufferMinutes} min', bg: AppColors.chip),
              ],
            ),
          ),
          const SizedBox(height: 10),
          const SoftCard(
            color: AppColors.successBg,
            padding: EdgeInsets.all(14),
            child: Row(
              children: [
                Icon(Icons.lightbulb_outline, color: AppColors.primary),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Tip: You can customise different hours for different days.',
                    style: AppText.body,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          SoftCard(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Quick Actions', style: AppText.title),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () =>
                            _copySelectedDayToAll(selectedDay, days, ref),
                        icon: const Icon(Icons.content_copy),
                        label: const Text('Apply to All Days'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _addHolidayOrBlock(context, ref),
                        icon: const Icon(Icons.beach_access_outlined),
                        label: const Text('Mark a Day as Holiday'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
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
          const SizedBox(height: 12),
          AppButton(
            label: 'Save Changes',
            icon: Icons.check,
            height: 52,
            onPressed: () => showToast(context, 'Availability updated.'),
          ),
        ],
      ),
    );
  }
}

class _WeekdayChip extends StatelessWidget {
  const _WeekdayChip({
    required this.label,
    required this.working,
    required this.selected,
    required this.onTap,
  });
  final String label;
  final bool working;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected
          ? AppColors.primary
          : working
              ? AppColors.successBg
              : AppColors.panel,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: selected ? AppColors.primary : AppColors.border,
          width: selected ? 2 : 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 3),
          child: Column(
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: selected ? Colors.white : AppColors.text,
                ),
              ),
              const SizedBox(height: 3),
              Icon(
                working ? Icons.check : Icons.remove,
                size: 14,
                color: selected ? Colors.white : AppColors.primary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ScheduleTimeField extends StatelessWidget {
  const _ScheduleTimeField({
    required this.label,
    required this.time,
    required this.onTap,
  });

  final String label;
  final String time;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: Colors.white.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadius.md),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
            child: Row(
              children: [
                const Icon(Icons.access_time,
                    size: 18, color: AppColors.primary),
                const SizedBox(width: 7),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(label, style: AppText.caption),
                      Text(
                        time,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.title,
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.keyboard_arrow_down, color: AppColors.primary),
              ],
            ),
          ),
        ),
      );
}
