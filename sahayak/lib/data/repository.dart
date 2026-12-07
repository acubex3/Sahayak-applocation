import 'models.dart';

/// Data contract used by the UI, implemented by `ApiSahayakRepository`.
abstract class SahayakRepository {
  Future<List<ServiceCategory>> getCategories();
  Future<List<Sahayak>> getSahayaks({String? categoryId});
  Future<Sahayak> getSahayak(String id);
}
