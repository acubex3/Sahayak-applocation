import 'package:flutter/material.dart' hide Text;
import 'package:sahayak/core/l10n/l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/async_states.dart';
import '../../core/widgets/ad_banner.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/scroll_page.dart';
import '../../data/booking_store.dart';
import '../../data/models.dart';
import '../booking/booking_widgets.dart';
import 'partner_widgets.dart';

class PartnerEarningsScreen extends ConsumerStatefulWidget {
  const PartnerEarningsScreen({super.key});

  @override
  ConsumerState<PartnerEarningsScreen> createState() =>
      _PartnerEarningsScreenState();
}

class _PartnerEarningsScreenState extends ConsumerState<PartnerEarningsScreen> {
  static const _labels = ['Today', 'This Week', 'This Month'];
  static const _titles = [
    "Today's Direct Earnings",
    'Last 7 Days Earnings',
    'Last 30 Days Earnings',
  ];
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final all = ref.watch(partnerBookingsProvider);
    final bookingsState = ref.watch(bookingLoadStateProvider);
    final now = DateTime.now();
    final done = all
        .where(
          (b) => b.status == BookingStatus.completed && b.completedAt != null,
        )
        .toList()
      ..sort((a, b) => b.completedAt!.compareTo(a.completedAt!));

    bool inPeriod(Booking b) {
      final t = b.completedAt!;
      return switch (_tab) {
        0 => sameDay(t, now),
        1 => now.difference(t).inDays < 7,
        _ => now.difference(t).inDays < 30,
      };
    }

    final period = done.where(inPeriod).toList();
    final earnings = period.fold<int>(0, (a, b) => a + b.finalAmount);

    // Last 7 days, oldest -> today.
    final days = List.generate(
      7,
      (i) => DateTime(now.year, now.month, now.day - (6 - i)),
    );
    final totals = [
      for (final d in days)
        done
            .where((b) => sameDay(b.completedAt!, d))
            .fold<int>(0, (a, b) => a + b.finalAmount),
    ];
    final weekTotal = totals.fold<int>(0, (a, b) => a + b);

    return ScrollPage(
      children: [
        const Text('Earnings', style: AppText.h1),
        const SizedBox(height: 2),
        const Text(
          'Customers pay you directly for completed bookings. SAHAYAK does not collect a commission.',
          style: AppText.caption,
        ),
        const SizedBox(height: 14),
        SegmentTabs(
          labels: _labels,
          index: _tab,
          onChanged: (i) => setState(() => _tab = i),
        ),
        const SizedBox(height: 14),
        SoftCard(
          gradient: AppColors.bannerGradient,
          borderColor: null,
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _titles[_tab],
                          style: const TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 4),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            rupees(earnings),
                            style: AppText.mono(
                              size: 28,
                              color: Colors.white,
                              weight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              const Text(
                'Keep the full service amount. Subscription plans are billed separately.',
                style: TextStyle(
                  fontSize: 10.5,
                  color: Color(0xFFDDEFD8),
                ),
              ),
            ],
          ),
        ),
        SectionHeader(
          'Weekly Breakdown',
          trailing: Text(
            rupees(weekTotal),
            style: AppText.mono(size: 12, color: AppColors.muted),
          ),
        ),
        SoftCard(
          padding: const EdgeInsets.fromLTRB(12, 16, 12, 12),
          child: SizedBox(
            height: 172,
            child: Column(
              children: [
                Expanded(
                  child: bookingsState.hasError
                      ? ErrorState(
                          error: bookingsState.error!,
                          onRetry: () => runBookingAction(
                            context,
                            ref.read(bookingStoreProvider.notifier).refresh,
                          ),
                        )
                      : bookingsState.isLoading && all.isEmpty
                          ? const Center(
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Semantics(
                              label:
                                  'Completed booking earnings for the last seven days',
                              child: CustomPaint(
                                painter: _EarningsGraphPainter(
                                  values: totals,
                                  color: AppColors.primary,
                                  gridColor: AppColors.border,
                                ),
                                child: const SizedBox.expand(),
                              ),
                            ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    for (var i = 0; i < days.length; i++)
                      Expanded(
                        child: Text(
                          _dayLabels[days[i].weekday - 1],
                          textAlign: TextAlign.center,
                          style: AppText.caption.copyWith(
                            fontWeight: i == days.length - 1
                                ? FontWeight.w800
                                : FontWeight.w500,
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const AdBanner(position: 'EARNINGS'),
        SectionHeader('Completed Bookings',
            action: 'Payment History',
            onAction: () => context.push('/payments')),
        if (done.isEmpty)
          const EmptyState(
            icon: Icons.payments_outlined,
            title: 'No completed jobs yet',
            message: 'Completed jobs and their amounts appear here.',
          ),
        for (final b in done.take(8))
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: SoftCard(
              radius: AppRadius.md,
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: const BoxDecoration(
                      color: AppColors.chip,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.bolt,
                      size: 17,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          b.service,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.title,
                        ),
                        Text(
                          '${formatWhen(b.completedAt!)} · Direct',
                          style: AppText.caption,
                        ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '+${rupees(b.finalAmount)}',
                        style: AppText.mono(
                          size: 13.5,
                          color: b.finalAmount > 0
                              ? AppColors.success
                              : b.finalAmount < 0
                                  ? AppColors.error
                                  : AppColors.text,
                        ),
                      ),
                      const Text('Direct payment', style: AppText.caption),
                    ],
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

const _dayLabels = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

class _EarningsGraphPainter extends CustomPainter {
  const _EarningsGraphPainter({
    required this.values,
    required this.color,
    required this.gridColor,
  });

  final List<int> values;
  final Color color;
  final Color gridColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty || size.isEmpty) return;
    const horizontalInset = 10.0;
    const verticalInset = 12.0;
    final chartWidth = size.width - horizontalInset * 2;
    final chartHeight = size.height - verticalInset * 2;
    final maxValue =
        values.fold<int>(0, (max, value) => value > max ? value : max);
    final range = maxValue == 0 ? 1.0 : maxValue.toDouble();
    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1;
    for (var row = 0; row < 3; row++) {
      final y = verticalInset + chartHeight * row / 2;
      canvas.drawLine(
        Offset(horizontalInset, y),
        Offset(size.width - horizontalInset, y),
        gridPaint,
      );
    }

    final points = <Offset>[
      for (var index = 0; index < values.length; index++)
        Offset(
          horizontalInset + chartWidth * index / (values.length - 1),
          verticalInset + chartHeight * (1 - values[index] / range),
        ),
    ];
    final line = Path()..moveTo(points.first.dx, points.first.dy);
    for (final point in points.skip(1)) {
      line.lineTo(point.dx, point.dy);
    }
    final fill = Path.from(line)
      ..lineTo(points.last.dx, size.height - verticalInset)
      ..lineTo(points.first.dx, size.height - verticalInset)
      ..close();
    canvas.drawPath(
      fill,
      Paint()
        ..color = color.withValues(alpha: 0.10)
        ..style = PaintingStyle.fill,
    );
    canvas.drawPath(
      line,
      Paint()
        ..color = color
        ..strokeWidth = 2.5
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke,
    );
    for (var index = 0; index < points.length; index++) {
      canvas.drawCircle(
        points[index],
        index == points.length - 1 ? 4 : 3,
        Paint()..color = index == points.length - 1 ? AppColors.accent : color,
      );
    }
  }

  @override
  bool shouldRepaint(_EarningsGraphPainter oldDelegate) =>
      oldDelegate.values != values ||
      oldDelegate.color != color ||
      oldDelegate.gridColor != gridColor;
}
