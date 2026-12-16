/// Quick filters applied to the Sahayak list of a category.
class ResultFilters {
  const ResultFilters({
    this.availableNow = false,
    this.minRating,
    this.maxKm,
    this.excludedSahayakId,
  });

  final bool availableNow;
  final double? minRating;
  final double? maxKm;
  final String? excludedSahayakId;

  bool get isEmpty =>
      !availableNow && minRating == null && maxKm == null;

  ResultFilters copyWith({
    bool? availableNow,
    double? minRating,
    double? maxKm,
    String? excludedSahayakId,
    bool clearMinRating = false,
    bool clearMaxKm = false,
    bool clearExcludedSahayakId = false,
  }) => ResultFilters(
    availableNow: availableNow ?? this.availableNow,
    minRating: clearMinRating ? null : (minRating ?? this.minRating),
    maxKm: clearMaxKm ? null : (maxKm ?? this.maxKm),
    excludedSahayakId: clearExcludedSahayakId
        ? null
        : (excludedSahayakId ?? this.excludedSahayakId),
  );
}
