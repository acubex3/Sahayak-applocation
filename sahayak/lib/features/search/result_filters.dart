/// Keeps the current Sahayak out of a category list when choosing a replacement.
class ResultFilters {
  const ResultFilters({this.excludedSahayakId});

  final String? excludedSahayakId;
}
