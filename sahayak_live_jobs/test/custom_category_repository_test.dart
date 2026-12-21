import 'package:flutter_test/flutter_test.dart';
import 'package:sahayak_live_jobs/features/live_jobs/data/live_jobs_repository.dart';
import 'package:sahayak_live_jobs/features/live_jobs/domain/live_jobs_models.dart';

void main() {
  test('custom Other category is sent and read from the API', () async {
    final client = _RecordingClient();
    final repository = ApiLiveJobsRepository(client);

    final created = await repository.createJob(
      CreateLiveJobRequest(
        title: 'Help with a pet',
        categoryId: 'other',
        customCategory: 'Pet Grooming',
        description: 'Care for a pet',
        experiencePreferred: 'Any',
        dailyRateInr: 500,
        durationDays: 1,
        workersNeeded: 1,
        startDate: DateTime(2026, 12, 20),
        workingHours: '9 AM to 5 PM',
        area: 'Koramangala',
        city: 'Bengaluru',
        pincode: '',
        landmarkNote: '',
      ),
    );

    expect(client.lastBody?['categoryId'], 'other');
    expect(client.lastBody?['customCategory'], 'Pet Grooming');
    expect(created.category, 'Pet Grooming');
    expect(created.customCategory, 'Pet Grooming');
  });
}

class _RecordingClient implements LiveJobsHttpClient {
  Map<String, dynamic>? lastBody;

  @override
  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, String>? queryParams,
  }) async =>
      const {};

  @override
  Future<Map<String, dynamic>> post(
    String path, {
    Map<String, dynamic>? body,
    String? idempotencyKey,
  }) async {
    lastBody = body;
    return {
      'data': {
        'id': 'job-1',
        'jobCode': 'WORK-1',
        'title': 'Help with a pet',
        'categoryId': 'other',
        'category': 'Pet Grooming',
        'customCategory': 'Pet Grooming',
        'description': 'Care for a pet',
        'fullDetails': 'Care for a pet',
        'experiencePreferred': 'Any',
        'clientName': 'Customer',
        'clientInitials': 'C',
        'clientVerified': true,
        'clientJobsPosted': 1,
        'clientRating': 4.8,
        'area': 'Koramangala',
        'city': 'Bengaluru',
        'pincode': '',
        'landmarkNote': '',
        'distanceKm': 2.5,
        'latitude': null,
        'longitude': null,
        'expiresAt': null,
        'promotionalAccess': false,
        'dailyRateInr': 500,
        'durationDays': 1,
        'totalVacancies': 1,
        'acceptedCount': 0,
        'status': 'OPEN',
        'startDate': '2026-12-20',
        'createdAt': '2026-12-19T10:00:00Z',
        'workingHours': '9 AM to 5 PM',
      },
    };
  }
}
