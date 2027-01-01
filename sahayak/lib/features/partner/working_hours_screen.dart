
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
  ConsumerState<WorkingHoursScreen> createState() =>
      _WorkingHoursScreenState();
}

class _WorkingHoursScreenState
    extends ConsumerState<WorkingHoursScreen> {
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
    'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'
  ];

  int _selectedWeekday = 1;

  String _fmt(int h, int m) =>
      formatTime(DateTime(2000, 1, 1, h, m));

  Future<void> _pickTime(
    BuildContext context,
    int hour,
    int minute,
    void Function(int h, int m) onPicked,
  ) async {
    final result = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: hour, minute: minute),
    );

    if (result != null) {
      onPicked(result.hour, result.minute);
    }
  }

  Future<void> _addHolidayOrBlock(
    BuildContext context,
    WidgetRef ref,
  ) async {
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

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => Dialog.fullscreen(
        child: StatefulBuilder(
          builder: (ctx, setModalState) => Scaffold(
            appBar: AppBar(
              title: const Text('Block Date / Time'),
              leading: IconButton(
                onPressed: () => Navigator.pop(ctx, false),
                icon: const Icon(Icons.close),
              ),
            ),
            body: SafeArea(
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  Text(
                    '${date.day}/${date.month}/${date.year}',
                    style: AppText.title,
                  ),
                  const SizedBox(height: 16),
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    title: const Text(
                      'Full day holiday / leave',
                      style: AppText.title,
                    ),
                    value: fullDay,
                    activeThumbColor: AppColors.primary,
                    onChanged: (value) {
                      setModalState(() => fullDay = value);
                    },
                  ),
                  if (!fullDay) ...[
                    const SizedBox(height: 12),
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
                            child: Text(
                              'From ${_fmt(start.hour, start.minute)}',
                            ),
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
                            child: Text(
                              'To ${_fmt(end.hour, end.minute)}',
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 18),
                  AppTextField(
                    hint: 'Reason (optional)',
                    controller: reason,
                  ),
                ],
              ),
            ),
            bottomNavigationBar: SafeArea(
              minimum: const EdgeInsets.all(20),
              child: AppButton(
                label: 'Save Block',
                onPressed: () => Navigator.pop(ctx, true),
              ),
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
          // Header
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
                  onTap: () => context.canPop()
                      ? context.pop()
                      : context.go('/p/home'),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Working Hours',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      SizedBox(height: 3),
                      Text(
                        'Manage your availability',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.calendar_month_outlined,
                  color: Colors.white,
                  size: 26,
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // Weekly schedule
          SoftCard(
            padding: const EdgeInsets.all(15),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Weekly Schedule',
                        style: AppText.h2,
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () => _copySelectedDayToAll(
                        selectedDay,
                        days,
                        ref,
                      ),
                      icon: const Icon(Icons.copy_rounded, size: 15),
                      label: const Text('Copy all'),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                Row(
                  children: [
                    for (var index = 0; index < 7; index++)
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 2,
                          ),
                          child: _WeekdayChip(
                            label: _dayShortNames[index],
                            working: days[index].isWorking,
                            selected:
                                days[index].weekday == _selectedWeekday,
                            onTap: () {
                              setState(() {
                                _selectedWeekday = days[index].weekday;
                              });
                            },
                          ),
                        ),
                      ),
                  ],
                ),

                const SizedBox(height: 16),

                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.panel,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    border: Border.all(color: AppColors.border),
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
                            selectedDay.isWorking
                                ? 'Available'
                                : 'Unavailable',
                            bg: selectedDay.isWorking
                                ? AppColors.successBg
                                : AppColors.border,
                            fg: selectedDay.isWorking
                                ? AppColors.success
                                : AppColors.muted,
                          ),
                          const SizedBox(width: 6),
                          Switch.adaptive(
                            value: selectedDay.isWorking,
                            activeThumbColor: AppColors.primary,
                            onChanged: (value) {
                              notifier.updateDay(
                                selectedDay.copyWith(isWorking: value),
                              );
                            },
                          ),
                        ],
                      ),

                      if (selectedDay.isWorking) ...[
                        const Divider(height: 20),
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
                                  (hour, minute) {
                                    notifier.updateDay(
                                      selectedDay.copyWith(
                                        startHour: hour,
                                        startMinute: minute,
                                      ),
                                    );
                                  },
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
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
                                  (hour, minute) {
                                    notifier.updateDay(
                                      selectedDay.copyWith(
                                        endHour: hour,
                                        endMinute: minute,
                                      ),
                                    );
                                  },
                                ),
                              ),
                            ),
                          ],
                        ),
                      ] else ...[
                        const Divider(height: 20),
                        const Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            'Not accepting bookings on this day.',
                            style: AppText.caption,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 12),

          // Break time
          SoftCard(
            padding: const EdgeInsets.all(15),
            child: Column(
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(9),
                      decoration: BoxDecoration(
                        color: AppColors.chip,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.free_breakfast_outlined,
                        color: AppColors.primary,
                        size: 21,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Text(
                        'Break Time',
                        style: AppText.title,
                      ),
                    ),
                    Switch.adaptive(
                      value: selectedDay.hasBreak,
                      activeThumbColor: AppColors.primary,
                      onChanged: (enabled) {
                        notifier.updateDay(
                          enabled
                              ? selectedDay.copyWith(
                                  breakStartHour: 13,
                                  breakStartMinute: 0,
                                  breakEndHour: 14,
                                  breakEndMinute: 0,
                                )
                              : selectedDay.copyWith(clearBreak: true),
                        );
                      },
                    ),
                  ],
                ),
                if (selectedDay.hasBreak) ...[
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _ScheduleTimeField(
                          label: 'From',
                          time: _fmt(
                            selectedDay.breakStartHour!,
                            selectedDay.breakStartMinute!,
                          ),
                          onTap: () => _pickTime(
                            context,
                            selectedDay.breakStartHour!,
                            selectedDay.breakStartMinute!,
                            (hour, minute) {
                              notifier.updateDay(
                                selectedDay.copyWith(
                                  breakStartHour: hour,
                                  breakStartMinute: minute,
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _ScheduleTimeField(
                          label: 'To',
                          time: _fmt(
                            selectedDay.breakEndHour!,
                            selectedDay.breakEndMinute!,
                          ),
                          onTap: () => _pickTime(
                            context,
                            selectedDay.breakEndHour!,
                            selectedDay.breakEndMinute!,
                            (hour, minute) {
                              notifier.updateDay(
                                selectedDay.copyWith(
                                  breakEndHour: hour,
                                  breakEndMinute: minute,
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),

          const SizedBox(height: 12),

          // Booking buffer
          SoftCard(
            padding: const EdgeInsets.all(15),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(9),
                  decoration: BoxDecoration(
                    color: AppColors.chip,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.timer_outlined,
                    color: AppColors.primary,
                    size: 21,
                  ),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    'Booking Buffer',
                    style: AppText.title,
                  ),
                ),
                Tag(
                  '${selectedDay.bufferMinutes} min',
                  bg: AppColors.chip,
                ),
              ],
            ),
          ),

          const SizedBox(height: 18),

          // Holidays and blocked slots
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Holidays & Blocked Slots',
                  style: AppText.h2,
                ),
              ),
              TextButton.icon(
                onPressed: () => _addHolidayOrBlock(context, ref),
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Add'),
              ),
            ],
          ),

          const SizedBox(height: 6),

          if (blocks.isEmpty)
            SoftCard(
              padding: const EdgeInsets.all(20),
              child: Center(
                child: Column(
                  children: [
                    Icon(
                      Icons.event_available_outlined,
                      size: 32,
                      color: AppColors.muted,
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'No holidays or blocked slots',
                      style: AppText.title,
                    ),
                    const SizedBox(height: 3),
                    const Text(
                      'Your upcoming availability is clear.',
                      style: AppText.caption,
                    ),
                  ],
                ),
              ),
            )
          else
            for (final block in blocks)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: SoftCard(
                  padding: const EdgeInsets.all(13),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(9),
                        decoration: BoxDecoration(
                          color: AppColors.error.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.event_busy_outlined,
                          color: AppColors.error,
                          size: 21,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${block.date.day}/${block.date.month}/${block.date.year}',
                              style: AppText.title,
                            ),
                            const SizedBox(height: 3),
                            Text(
                              block.isFullDay
                                  ? 'Full day'
                                  : '${_fmt(block.startHour!, block.startMinute ?? 0)} - ${_fmt(block.endHour!, block.endMinute ?? 0)}',
                              style: AppText.caption,
                            ),
                            Text(
                              block.reason,
                              style: AppText.caption,
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Remove block',
                        icon: const Icon(
                          Icons.delete_outline,
                          color: AppColors.error,
                          size: 21,
                        ),
                        onPressed: () {
                          ref
                              .read(blockedSlotsProvider.notifier)
                              .removeBlock(block.id);
                        },
                      ),
                    ],
                  ),
                ),
              ),

          const SizedBox(height: 16),

          AppButton(
            label: 'Save Changes',
            icon: Icons.check,
            height: 50,
            onPressed: () {
              showToast(context, 'Availability updated.');
            },
          ),

          const SizedBox(height: 12),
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
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: selected ? AppColors.primary : AppColors.border,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 2),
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
              const SizedBox(height: 5),
              Icon(
                working ? Icons.check_circle : Icons.remove_circle_outline,
                size: 13,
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
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 10,
            vertical: 11,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.access_time,
                size: 18,
                color: AppColors.primary,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: AppText.caption),
                    const SizedBox(height: 2),
                    Text(
                      time,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.title,
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.keyboard_arrow_down,
                color: AppColors.muted,
                size: 19,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
