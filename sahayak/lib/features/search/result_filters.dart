/// Quick filters applied to the Sahayak list of a category.
class ResultFilters {
  const ResultFilters({
    this.availableNow = false,
    this.minRating,
    this.maxKm,
    this.maxFee,
  });

  final bool availableNow;
  final double? minRating;
  final double? maxKm;
  final int? maxFee;

  bool get isEmpty =>
      !availableNow && minRating == null && maxKm == null && maxFee == null;

  ResultFilters copyWith({
    bool? availableNow,
    double? minRating,
    double? maxKm,
    int? maxFee,
    bool clearMinRating = false,
    bool clearMaxKm = false,
    bool clearMaxFee = false,
  }) => ResultFilters(
    availableNow: availableNow ?? this.availableNow,
    minRating: clearMinRating ? null : (minRating ?? this.minRating),
    maxKm: clearMaxKm ? null : (maxKm ?? this.maxKm),
    maxFee: clearMaxFee ? null : (maxFee ?? this.maxFee),
  );
}
