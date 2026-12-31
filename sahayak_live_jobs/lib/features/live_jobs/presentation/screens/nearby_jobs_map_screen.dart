import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../domain/live_jobs_models.dart';
import '../providers/live_jobs_providers.dart';
import '../theme/live_jobs_theme.dart';
import '../widgets/live_jobs_widgets.dart';

class NearbyJobsMapScreen extends ConsumerStatefulWidget {
  const NearbyJobsMapScreen({super.key});

  @override
  ConsumerState<NearbyJobsMapScreen> createState() =>
      _NearbyJobsMapScreenState();
}

class _NearbyJobsMapScreenState extends ConsumerState<NearbyJobsMapScreen> {
  int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    final radiusKm = ref.watch(selectedRadiusKmProvider);
    final jobsState = ref.watch(filteredLiveJobsProvider);
    final locationState = ref.watch(liveJobsViewerLocationProvider);
    if (jobsState.isLoading || locationState.isLoading) {
      return const Scaffold(
        backgroundColor: LiveJobsColors.scaffoldBg,
        body: SafeArea(child: LiveJobsLoadingState()),
      );
    }
    if (jobsState.hasError || locationState.hasError) {
      return Scaffold(
        backgroundColor: LiveJobsColors.scaffoldBg,
        body: SafeArea(
          child: LiveJobsErrorState(
            error: jobsState.error ?? locationState.error!,
            onRetry: () {
              ref.invalidate(liveJobsFeedProvider);
              ref.invalidate(liveJobsViewerLocationProvider);
            },
          ),
        ),
      );
    }
    final jobs = jobsState.requireValue;
    final location = locationState.valueOrNull;
    final selectedJob =
        jobs.isNotEmpty ? jobs[_selectedIndex.clamp(0, jobs.length - 1)] : null;

    return Scaffold(
      backgroundColor: LiveJobsColors.scaffoldBg,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          child: Column(
            children: [
              // Top App Bar
              Row(
                children: [
                  LiveJobsCircleIconButton(
                    icon: Icons.arrow_back_rounded,
                    onTap: () => popOrGoToLiveJobsDashboard(context),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Nearby Work',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: LiveJobsColors.textPrimary,
                          ),
                        ),
                        Text(
                          'Within $radiusKm km radius',
                          style: const TextStyle(
                            fontSize: 12,
                            color: LiveJobsColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  LiveJobsCircleIconButton(
                    icon: Icons.refresh_rounded,
                    onTap: () => ref.invalidate(liveJobsFeedProvider),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Search Radius Card
              LiveJobsCard(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                child: Row(
                  children: [
                    const Text(
                      'Search Radius',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: LiveJobsColors.textPrimary,
                      ),
                    ),
                    const Spacer(),
                    InkWell(
                      onTap: () {
                        final next = switch (radiusKm) {
                          25 => 50,
                          50 => 100,
                          _ => 25,
                        };
                        ref.read(selectedRadiusKmProvider.notifier).state =
                            next;
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: LiveJobsColors.innerSurface,
                          borderRadius:
                              BorderRadius.circular(LiveJobsDimens.pillRadius),
                          border: Border.all(color: LiveJobsColors.borderLight),
                        ),
                        child: Text(
                          'Within $radiusKm km',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: LiveJobsColors.textPrimary,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Interactive Concentric Radar Map
              Expanded(
                child: Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: LiveJobsColors.innerSurface,
                    borderRadius:
                        BorderRadius.circular(LiveJobsDimens.cardRadius),
                    border: Border.all(color: LiveJobsColors.borderLight),
                  ),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final w = constraints.maxWidth;
                      final h = constraints.maxHeight;
                      final mapSize = Size(w, h);
                      final locatedJobs = jobs
                          .asMap()
                          .entries
                          .where((entry) =>
                              _pinOffset(
                                  entry.value, location, mapSize, radiusKm) !=
                              null)
                          .take(8)
                          .toList();

                      return Stack(
                        children: [
                          CustomPaint(
                            size: Size(w, h),
                            painter: _RadarRingsPainter(),
                          ),
                          if (location != null)
                            Center(
                              child: Container(
                                width: 20,
                                height: 20,
                                decoration: BoxDecoration(
                                  color: LiveJobsColors.primaryDarkGreen,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: LiveJobsColors.accentBrightGreen,
                                    width: 4,
                                  ),
                                ),
                              ),
                            ),
                          if (locatedJobs.isEmpty)
                            Center(
                              child: Padding(
                                padding: const EdgeInsets.all(24),
                                child: Text(
                                  location == null
                                      ? 'Add saved coordinates to your profile to see map pins.'
                                      : 'No work with approximate map coordinates is available in this area.',
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    color: LiveJobsColors.textSecondary,
                                  ),
                                ),
                              ),
                            ),
                          // Interactive Job Pins
                          for (final entry in locatedJobs)
                            if (_pinOffset(
                                    entry.value, location, mapSize, radiusKm)
                                case final offset?)
                              Positioned(
                                left: offset.dx,
                                top: offset.dy,
                                child: _MapPinPill(
                                  job: entry.value,
                                  isSelected: entry.key == _selectedIndex,
                                  onTap: () => setState(
                                      () => _selectedIndex = entry.key),
                                ),
                              ),
                          // Bottom Caption Pill
                          Positioned(
                            left: 12,
                            bottom: 12,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 5),
                              decoration: BoxDecoration(
                                color: LiveJobsColors.cardWhite,
                                borderRadius: BorderRadius.circular(
                                    LiveJobsDimens.pillRadius),
                                border: Border.all(
                                    color: LiveJobsColors.borderLight),
                              ),
                              child: const Text(
                                'Approximate zones shown prior to acceptance',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: LiveJobsColors.textSecondary,
                                ),
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // Selected Job Preview Card
              if (selectedJob != null)
                LiveJobsCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          LiveJobsStatusPill.softGreen(
                            '${selectedJob.remainingVacancies} Positions Left',
                          ),
                          const Spacer(),
                          Text(
                            selectedJob.distanceKm == null
                                ? selectedJob.city
                                : '${selectedJob.distanceKm!.toStringAsFixed(1)} km • ${selectedJob.city}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: LiveJobsColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        selectedJob.title,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: LiveJobsColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Text(
                            '₹${selectedJob.dailyRateInr}/day • ${selectedJob.durationDays} ${selectedJob.durationDays == 1 ? 'Day' : 'Days'}',
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: LiveJobsColors.textPrimary,
                            ),
                          ),
                          const Spacer(),
                          LiveJobsPrimaryButton(
                            label: 'View Details',
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 9),
                            onPressed: () => context
                                .push('/live-jobs/details/${selectedJob.id}'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Offset? _pinOffset(
    LiveJob job,
    LiveJobsViewerLocation? location,
    Size size,
    int radiusKm,
  ) {
    if (location == null || job.latitude == null || job.longitude == null) {
      return null;
    }
    final latitudeRadians = location.latitude * math.pi / 180;
    final eastKm = (job.longitude! - location.longitude) *
        111.32 *
        math.cos(latitudeRadians);
    final northKm = (job.latitude! - location.latitude) * 111.32;
    final pixelsPerKm = size.shortestSide * 0.4 / radiusKm;
    final left = size.width / 2 + eastKm * pixelsPerKm - 55;
    final top = size.height / 2 - northKm * pixelsPerKm - 14;
    return Offset(
      left.clamp(0.0, math.max(0.0, size.width - 110)).toDouble(),
      top.clamp(0.0, math.max(0.0, size.height - 28)).toDouble(),
    );
  }
}

class _MapPinPill extends StatelessWidget {
  final LiveJob job;
  final bool isSelected;
  final VoidCallback onTap;

  const _MapPinPill({
    required this.job,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected
              ? LiveJobsColors.primaryDarkGreen
              : LiveJobsColors.cardWhite,
          borderRadius: BorderRadius.circular(LiveJobsDimens.pillRadius),
          border: Border.all(
            color: isSelected
                ? LiveJobsColors.primaryDarkGreen
                : LiveJobsColors.borderLight,
          ),
          boxShadow: const [
            BoxShadow(
              color: Color(0x14000000),
              blurRadius: 6,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.location_on_outlined,
              size: 13,
              color: isSelected ? Colors.white : LiveJobsColors.textPrimary,
            ),
            const SizedBox(width: 4),
            Text(
              job.distanceKm == null
                  ? '₹${job.dailyRateInr} • Distance unknown'
                  : '₹${job.dailyRateInr} • ${job.distanceKm!.toStringAsFixed(1)} km',
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: isSelected ? Colors.white : LiveJobsColors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RadarRingsPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final paint = Paint()
      ..color = const Color(0xFFBCC9BE)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1;

    canvas.drawCircle(center, size.shortestSide * 0.22, paint);
    canvas.drawCircle(center, size.shortestSide * 0.40, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
