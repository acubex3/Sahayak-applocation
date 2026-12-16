import 'package:sahayak_live_jobs/features/live_jobs/data/live_jobs_repository.dart';

import '../core/network/api_client.dart';

class SahayakLiveJobsApiClient implements LiveJobsHttpClient {
  final ApiClient _api;

  const SahayakLiveJobsApiClient(this._api);

  @override
  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, String>? queryParams,
  }) =>
      _api.get(path, queryParams: queryParams);

  @override
  Future<Map<String, dynamic>> post(
    String path, {
    Map<String, dynamic>? body,
    String? idempotencyKey,
  }) =>
      _api.post(path, body: body, idempotencyKey: idempotencyKey);
}
