import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/live_jobs_repository.dart';
import '../../domain/live_jobs_models.dart';

enum LiveJobsFeedFilter {
  allJobs('All Work', 'ALL'),
  nearby('Nearby', 'NEARBY'),
  oneDay('One Day', 'ONE_DAY'),
  multipleDays('Multiple Days', 'MULTIPLE_DAYS');

  final String label;
  final String apiValue;
  const LiveJobsFeedFilter(this.label, this.apiValue);
}

final liveJobsRepositoryProvider = Provider<LiveJobsRepository>(
  (ref) => const ApiLiveJobsRepository(UnconfiguredLiveJobsHttpClient()),
);

final liveJobsAuthenticatedProvider = Provider<bool>((ref) => false);
final liveJobsIsSahayakProvider = Provider<bool>((ref) => false);
final liveJobsViewerNameProvider = Provider<String?>((ref) => null);
final liveJobsViewerLocationProvider =
    FutureProvider<LiveJobsViewerLocation?>((ref) async => null);
final liveJobPostingAccessProvider = FutureProvider<LiveJobPostingAccess>(
    (ref) async => const LiveJobPostingAccess());

final selectedRadiusKmProvider = StateProvider<int>((ref) => 100);
final liveJobsSearchQueryProvider = StateProvider<String>((ref) => '');
final liveJobsFeedFilterProvider =
    StateProvider<LiveJobsFeedFilter>((ref) => LiveJobsFeedFilter.allJobs);

final liveJobsCategoriesProvider = FutureProvider<List<LiveJobCategory>>(
  (ref) => ref.watch(liveJobsRepositoryProvider).fetchCategories(),
);

final liveJobsFeedProvider = FutureProvider<List<LiveJob>>((ref) async {
  final location = await ref.watch(liveJobsViewerLocationProvider.future);
  return ref.watch(liveJobsRepositoryProvider).fetchLiveJobs(
        search: ref.watch(liveJobsSearchQueryProvider),
        filter: ref.watch(liveJobsFeedFilterProvider).apiValue,
        radiusKm: ref.watch(selectedRadiusKmProvider),
        latitude: location?.latitude,
        longitude: location?.longitude,
      );
});

final filteredLiveJobsProvider = Provider<AsyncValue<List<LiveJob>>>(
  (ref) => ref.watch(liveJobsFeedProvider),
);

final jobByIdProvider =
    FutureProvider.autoDispose.family<LiveJob, String>((ref, jobId) async {
  final location = await ref.watch(liveJobsViewerLocationProvider.future);
  return ref.watch(liveJobsRepositoryProvider).fetchJob(
        jobId,
        latitude: location?.latitude,
        longitude: location?.longitude,
      );
});

final postedJobsProvider = FutureProvider.autoDispose<MyPostedJobsSummary>(
  (ref) => ref.watch(liveJobsRepositoryProvider).fetchMyPostedJobs(),
);

final jobApplicantsProvider =
    FutureProvider.autoDispose.family<List<JobApplicant>, String>(
  (ref, jobId) => ref.watch(liveJobsRepositoryProvider).fetchApplicants(jobId),
);

final workerWorkItemsProvider =
    FutureProvider.autoDispose<List<WorkerWorkItem>>(
  (ref) => ref.watch(liveJobsRepositoryProvider).fetchMyWorkItems(),
);

final workerEarningsProvider =
    FutureProvider.autoDispose<WorkerEarningsSummary>(
  (ref) => ref.watch(liveJobsRepositoryProvider).fetchEarnings(),
);

final workerBillingProvider = FutureProvider.autoDispose<WorkerBillingSummary>(
  (ref) => ref.watch(liveJobsRepositoryProvider).fetchWorkerBilling(),
);

final liveJobNotificationsProvider =
    FutureProvider.autoDispose<List<LiveJobNotification>>((ref) async {
  if (!ref.watch(liveJobsAuthenticatedProvider)) return const [];
  return ref.watch(liveJobsRepositoryProvider).fetchNotifications();
});

final blockedLiveJobsUsersProvider =
    FutureProvider.autoDispose<List<BlockedLiveJobsUser>>((ref) async {
  if (!ref.watch(liveJobsAuthenticatedProvider)) return const [];
  return ref.watch(liveJobsRepositoryProvider).fetchBlockedUsers();
});

final liveJobsActionsProvider = Provider<LiveJobsActions>(
  (ref) => LiveJobsActions(ref),
);

class LiveJobsActions {
  final Ref _ref;

  const LiveJobsActions(this._ref);

  Future<LiveJob> createJob(CreateLiveJobRequest request) async {
    final job = await _ref.read(liveJobsRepositoryProvider).createJob(request);
    _ref.invalidate(liveJobsFeedProvider);
    _ref.invalidate(postedJobsProvider);
    return job;
  }

  Future<void> cancelJob(String jobId) async {
    await _ref.read(liveJobsRepositoryProvider).cancelJob(jobId);
    _ref.invalidate(liveJobsFeedProvider);
    _ref.invalidate(jobByIdProvider(jobId));
    _ref.invalidate(postedJobsProvider);
    _ref.invalidate(jobApplicantsProvider(jobId));
    _ref.invalidate(liveJobNotificationsProvider);
  }

  Future<WorkerWorkItem> acceptJob(String jobId) async {
    final item = await _ref.read(liveJobsRepositoryProvider).acceptJob(jobId);
    _ref.invalidate(liveJobsFeedProvider);
    _ref.invalidate(jobByIdProvider(jobId));
    _ref.invalidate(postedJobsProvider);
    _ref.invalidate(workerWorkItemsProvider);
    _ref.invalidate(workerEarningsProvider);
    _ref.invalidate(jobApplicantsProvider(jobId));
    _ref.invalidate(liveJobNotificationsProvider);
    return item;
  }

  Future<WorkerWorkItem> completeWork(String assignmentId, String jobId) async {
    final item =
        await _ref.read(liveJobsRepositoryProvider).completeWork(assignmentId);
    _ref.invalidate(workerWorkItemsProvider);
    _ref.invalidate(workerEarningsProvider);
    _ref.invalidate(workerBillingProvider);
    _ref.invalidate(postedJobsProvider);
    _ref.invalidate(liveJobsFeedProvider);
    _ref.invalidate(jobByIdProvider(jobId));
    _ref.invalidate(liveJobNotificationsProvider);
    return item;
  }

  Future<void> markNotificationsRead() async {
    await _ref.read(liveJobsRepositoryProvider).markNotificationsRead();
    _ref.invalidate(liveJobNotificationsProvider);
  }

  Future<void> submitReport({
    required String jobId,
    String? targetUserId,
    required String reason,
  }) async {
    await _ref.read(liveJobsRepositoryProvider).submitReport(
          jobId: jobId,
          targetUserId: targetUserId,
          reason: reason,
        );
  }

  Future<void> blockUser({
    required String jobId,
    String? targetUserId,
  }) async {
    await _ref.read(liveJobsRepositoryProvider).blockUser(
          jobId: jobId,
          targetUserId: targetUserId,
        );
    _ref.invalidate(liveJobsFeedProvider);
    _ref.invalidate(jobByIdProvider(jobId));
    _ref.invalidate(jobApplicantsProvider(jobId));
    _ref.invalidate(blockedLiveJobsUsersProvider);
  }

  Future<void> unblockUser(String userId) async {
    await _ref.read(liveJobsRepositoryProvider).unblockUser(userId);
    _ref.invalidate(blockedLiveJobsUsersProvider);
    _ref.invalidate(liveJobsFeedProvider);
  }
}
