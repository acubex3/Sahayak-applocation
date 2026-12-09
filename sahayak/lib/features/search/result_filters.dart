/// Quick filters applied to the Sahayak list of a category.
class ResultFilters {
  const ResultFilters({
    this.availableNow = false,
    this.minRating,
    this.maxKm,
  });

  final bool availableNow;
  final double? minRating;
  final double? maxKm;

  bool get isEmpty =>
      !availableNow && minRating == null && maxKm == null;

  ResultFilters copyWith({
    bool? availableNow,
    double? minRating,
    double? maxKm,
    bool clearMinRating = false,
    bool clearMaxKm = false,
  }) => ResultFilters(
    availableNow: availableNow ?? this.availableNow,
    minRating: clearMinRating ? null : (minRating ?? this.minRating),
    maxKm: clearMaxKm ? null : (maxKm ?? this.maxKm),
  );
}
