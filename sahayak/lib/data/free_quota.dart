import 'models.dart';

/// A Sahayak's first clients are free of platform commission.
const int freeClientLimit = 3;

class FreeQuota {
  const FreeQuota(this.freeClientIds);

  /// Customer ids that are in the free allowance, in order of first completed job.
  final Set<String> freeClientIds;

  int get used => freeClientIds.length;
  int get remaining => freeClientLimit - used;
  bool get exhausted => used >= freeClientLimit;

  bool isFree(Booking b) => freeClientIds.contains(b.customerId);

  /// Commission for one job: nothing for free clients, otherwise [rate] of the amount.
  int fee(Booking b, double rate) => isFree(b) ? 0 : (b.finalAmount * rate).round();

  static FreeQuota of(Iterable<Booking> bookings) {
    final done = bookings
        .where((b) => b.status == BookingStatus.completed && b.completedAt != null)
        .toList()
      ..sort((a, b) => a.completedAt!.compareTo(b.completedAt!));
    final ids = <String>{};
    for (final b in done) {
      if (ids.length >= freeClientLimit) break;
      ids.add(b.customerId);
    }
    return FreeQuota(ids);
  }
}
