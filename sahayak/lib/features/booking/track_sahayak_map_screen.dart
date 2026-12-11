import 'package:flutter/material.dart' hide Text;
import 'package:sahayak/core/l10n/l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/async_states.dart';
import '../../core/widgets/common.dart';
import '../../data/app_data_providers.dart';
import '../../data/booking_store.dart';
import '../../data/models.dart';

class TrackSahayakMapScreen extends ConsumerWidget {
  const TrackSahayakMapScreen({super.key, required this.bookingId});
  final String bookingId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final booking = ref.watch(bookingByIdProvider(bookingId));
    final liveMap = ref.watch(liveLocationProvider);
    final snapshot = liveMap[bookingId];

    if (booking == null) {
      return const Scaffold(
        body: SafeArea(
          child: Padding(
            padding: EdgeInsets.all(16),
            child: Column(
              children: [
                PageHeader(title: 'Track Sahayak'),
                EmptyState(icon: Icons.search_off, title: 'Booking not found'),
              ],
            ),
          ),
        ),
      );
    }

    final isTravelling = booking.status == BookingStatus.onTheWay;
    final destLat = booking.destinationLat ?? 12.9784;
    final destLng = booking.destinationLng ?? 77.6408;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: PageHeader(
                title: 'Track ${booking.sahayakName}',
                subtitle: booking.reference,
              ),
            ),
            Expanded(
              child: !isTravelling || snapshot == null
                  ? Padding(
                      padding: const EdgeInsets.all(20),
                      child: Center(
                        child: SoftCard(
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 60,
                                height: 60,
                                decoration: const BoxDecoration(
                                  color: AppColors.panel,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.location_off_outlined,
                                  size: 28,
                                  color: AppColors.muted,
                                ),
                              ),
                              const SizedBox(height: 14),
                              const Text(
                                'Live Location Unavailable',
                                style: AppText.h2,
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 6),
                              Text(
                                isTravelling
                                    ? 'Waiting for ${booking.sahayakName} to share a live location update.'
                                    : 'Live location sharing is only active while the Sahayak is travelling to your service address.',
                                style: AppText.body,
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        ),
                      ),
                    )
                  : Stack(
                      children: [
                        GoogleMap(
                          initialCameraPosition: CameraPosition(
                            target: LatLng(snapshot.lat, snapshot.lng),
                            zoom: 14.5,
                          ),
                          markers: {
                            Marker(
                              markerId: const MarkerId('sahayak'),
                              position: LatLng(snapshot.lat, snapshot.lng),
                              infoWindow: InfoWindow(
                                title: booking.sahayakName,
                                snippet: snapshot.statusLabel,
                              ),
                            ),
                            Marker(
                              markerId: const MarkerId('destination'),
                              position: LatLng(destLat, destLng),
                              icon: BitmapDescriptor.defaultMarkerWithHue(
                                BitmapDescriptor.hueGreen,
                              ),
                              infoWindow: InfoWindow(
                                title: 'Service Location',
                                snippet: booking.address,
                              ),
                            ),
                          },
                          polylines: {
                            Polyline(
                              polylineId: const PolylineId('route'),
                              color: AppColors.primary,
                              width: 4,
                              points: [
                                LatLng(snapshot.lat, snapshot.lng),
                                LatLng(destLat, destLng),
                              ],
                            ),
                          },
                          myLocationButtonEnabled: false,
                          zoomControlsEnabled: true,
                        ),
                        Positioned(
                          left: 16,
                          right: 16,
                          bottom: 16,
                          child: SoftCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.directions_bike,
                                      color: AppColors.primary,
                                      size: 18,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        snapshot.statusLabel,
                                        style: AppText.title,
                                      ),
                                    ),
                                    if (snapshot.etaMinutes != null)
                                      Tag(
                                        '~${snapshot.etaMinutes} min',
                                        bg: AppColors.successBg,
                                        fg: AppColors.success,
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  'Destination: ${booking.address}',
                                  style: AppText.caption,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Last updated: ${formatTime(snapshot.updatedAt)}',
                                  style: AppText.caption,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
