import '../core/errors/app_exceptions.dart';
import 'mock_data.dart';
import 'models.dart';

/// Data contract used by the UI. A real implementation backed by the
/// Spring Boot REST API (Dio) can replace [MockSahayakRepository] later
/// without touching any screen.
abstract class SahayakRepository {
  Future<List<ServiceCategory>> getCategories();
  Future<List<Sahayak>> getSahayaks({String? categoryId});
  Future<Sahayak> getSahayak(String id);
}

class MockSahayakRepository implements SahayakRepository {
  static const Duration _latency = Duration(milliseconds: 600);

  @override
  Future<List<ServiceCategory>> getCategories() async {
    await Future<void>.delayed(_latency);
    return MockData.categories;
  }

  @override
  Future<List<Sahayak>> getSahayaks({String? categoryId}) async {
    await Future<void>.delayed(_latency);
    final list = categoryId == null
        ? MockData.sahayaks
        : MockData.sahayaks.where((s) => s.categoryId == categoryId).toList();
    final sorted = [...list]
      ..sort((a, b) => a.distanceKm.compareTo(b.distanceKm));
    return sorted;
  }

  @override
  Future<Sahayak> getSahayak(String id) async {
    await Future<void>.delayed(_latency);
    for (final s in MockData.sahayaks) {
      if (s.id == id) return s;
    }
    throw const NotFoundException('Sahayak not found');
  }
}
