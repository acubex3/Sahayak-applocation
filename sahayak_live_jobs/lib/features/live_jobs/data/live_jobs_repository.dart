import '../domain/live_jobs_models.dart';

abstract interface class LiveJobsHttpClient {
  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, String>? queryParams,
  });

  Future<Map<String, dynamic>> post(
    String path, {
    Map<String, dynamic>? body,
    String? idempotencyKey,
  });
}

abstract interface class LiveJobsRepository {
  Future<List<LiveJobCategory>> fetchCategories();
  Future<List<LiveJob>> fetchLiveJobs({
    String? search,
    String? filter,
    int radiusKm = 100,
    double? latitude,
    double? longitude,
  });
  Future<LiveJob> fetchJob(String jobId, {double? latitude, double? longitude});
  Future<LiveJob> createJob(CreateLiveJobRequest request);
  Future<MyPostedJobsSummary> fetchMyPostedJobs();
  Future<void> cancelJob(String jobId);
  Future<List<JobApplicant>> fetchApplicants(String jobId);
  Future<WorkerWorkItem> acceptJob(String jobId);
  Future<List<WorkerWorkItem>> fetchMyWorkItems();
  Future<WorkerWorkItem> completeWork(String assignmentId);
  Future<WorkerEarningsSummary> fetchEarnings();
  Future<WorkerBillingSummary> fetchWorkerBilling();
  Future<List<LiveJobNotification>> fetchNotifications();
  Future<void> markNotificationsRead();
  Future<void> submitReport({
    required String jobId,
    String? targetUserId,
    required String reason,
  });
  Future<void> blockUser({required String jobId, String? targetUserId});
  Future<List<BlockedLiveJobsUser>> fetchBlockedUsers();
  Future<void> unblockUser(String userId);
}

class ApiLiveJobsRepository implements LiveJobsRepository {
  final LiveJobsHttpClient _client;

  const ApiLiveJobsRepository(this._client);

  @override
  Future<List<LiveJobCategory>> fetchCategories() async {
    final list = _asList(_data(await _client.get('/live-jobs/categories')));
    return list
        .map((item) => LiveJobCategory(
              id: _string(item, 'id'),
              name: _string(item, 'name'),
            ))
        .toList();
  }

  @override
  Future<List<LiveJob>> fetchLiveJobs({
    String? search,
    String? filter,
    int radiusKm = 100,
    double? latitude,
    double? longitude,
  }) async {
    final query = <String, String>{
      'radiusKm': '$radiusKm',
      if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
      if (filter != null && filter != 'ALL') 'filter': filter,
      if (latitude != null && longitude != null) ...{
        'lat': '$latitude',
        'lng': '$longitude',
      },
    };
    final list =
        _asList(_data(await _client.get('/live-jobs', queryParams: query)));
    return list.map(_liveJob).toList();
  }

  @override
  Future<LiveJob> fetchJob(String jobId,
      {double? latitude, double? longitude}) async {
    final response = await _client.get(
      '/live-jobs/$jobId',
      queryParams: latitude != null && longitude != null
          ? {'lat': '$latitude', 'lng': '$longitude'}
          : null,
    );
    return _liveJob(_asMap(_data(response)));
  }

  @override
  Future<LiveJob> createJob(CreateLiveJobRequest request) async {
    final response = await _client.post(
      '/live-jobs',
      body: {
        'title': request.title,
        'categoryId': request.categoryId,
        if (request.customCategory != null)
          'customCategory': request.customCategory,
        'description': request.description,
        'experiencePreferred': request.experiencePreferred,
        'dailyRateInr': request.dailyRateInr,
        'durationDays': request.durationDays,
        'workersNeeded': request.workersNeeded,
        'startDate': _dateOnly(request.startDate),
        'workingHours': request.workingHours,
        'area': request.area,
        'city': request.city,
        'pincode': request.pincode,
        'landmarkNote': request.landmarkNote,
        if (request.latitude != null && request.longitude != null) ...{
          'latitude': request.latitude,
          'longitude': request.longitude,
        },
        if (request.expiresAt != null)
          'expiresAt': request.expiresAt!.toUtc().toIso8601String(),
      },
    );
    return _liveJob(_asMap(_data(response)));
  }

  @override
  Future<MyPostedJobsSummary> fetchMyPostedJobs() async {
    final data = _asMap(_data(await _client.get('/live-jobs/my-posted')));
    return MyPostedJobsSummary(
      jobs: _asList(data['jobs']).map(_liveJob).toList(),
      totalPosted: _integer(data['totalPosted']),
      activeJobs: _integer(data['activeJobs']),
      workersAccepted: _integer(data['workersAccepted']),
      completedJobs: _integer(data['completedJobs']),
    );
  }

  @override
  Future<void> cancelJob(String jobId) async {
    await _client.post('/live-jobs/$jobId/cancel');
  }

  @override
  Future<List<JobApplicant>> fetchApplicants(String jobId) async {
    final list =
        _asList(_data(await _client.get('/live-jobs/$jobId/applicants')));
    return list.map((item) => _applicant(item, jobId)).toList();
  }

  @override
  Future<WorkerWorkItem> acceptJob(String jobId) async {
    final response = await _client.post('/live-jobs/$jobId/accept');
    return _workItem(_asMap(_data(response)));
  }

  @override
  Future<List<WorkerWorkItem>> fetchMyWorkItems() async {
    final list = _asList(_data(await _client.get('/live-jobs/my-work')));
    return list.map((item) => _workItem(_asMap(item))).toList();
  }

  @override
  Future<WorkerWorkItem> completeWork(String assignmentId) async {
    final response =
        await _client.post('/live-jobs/assignments/$assignmentId/complete');
    return _workItem(_asMap(_data(response)));
  }

  @override
  Future<WorkerEarningsSummary> fetchEarnings() async {
    final data = _asMap(_data(await _client.get('/live-jobs/earnings')));
    return WorkerEarningsSummary(
      workItems: _asList(data['workItems'])
          .map((item) => _workItem(_asMap(item)))
          .toList(),
      totalEstimatedInr: _integer(data['totalEstimatedInr']),
      completedEstimatedInr: _integer(data['completedEstimatedInr']),
      upcomingEstimatedInr: _integer(data['upcomingEstimatedInr']),
      averageDailyRateInr: _integer(data['averageDailyRateInr']),
    );
  }

  @override
  Future<WorkerBillingSummary> fetchWorkerBilling() async {
    final data = _asMap(_data(await _client.get('/live-jobs/worker-billing')));
    final invoices = _asList(data['invoices']).map((item) {
      final status = _string(item, 'status').toUpperCase();
      return BillingInvoice(
        invoiceId: _string(item, 'invoiceId'),
        periodAndMeta: _string(item, 'periodAndMeta'),
        amountInr: _integer(item['amountInr']),
        status: status == 'PAID' ? InvoiceStatus.paid : InvoiceStatus.due,
      );
    }).toList();
    return WorkerBillingSummary(
      billingConfigured: data['billingConfigured'] == true,
      outstandingBalanceInr: _integer(data['outstandingBalanceInr']),
      dueDateLabel: _nullableString(data['dueDateLabel']),
      jobsCompleted: _integer(data['jobsCompleted']),
      freeAllowanceUsed: _integer(data['freeAllowanceUsed']),
      freeAllowanceTotal: _nullableInteger(data['freeAllowanceTotal']),
      totalChargesInr: _integer(data['totalChargesInr']),
      amountPaidInr: _integer(data['amountPaidInr']),
      invoices: invoices,
    );
  }

  @override
  Future<List<LiveJobNotification>> fetchNotifications() async {
    final list = _asList(_data(await _client.get('/live-jobs/notifications')));
    return list
        .map((item) => LiveJobNotification(
              id: _string(item, 'id'),
              title: _string(item, 'title'),
              body: _string(item, 'body'),
              timeAgo: _relativeTime(_dateTime(item['createdAt'])),
              isUnread: item['unread'] == true,
            ))
        .toList();
  }

  @override
  Future<void> markNotificationsRead() async {
    await _client.post('/live-jobs/notifications/read-all');
  }

  @override
  Future<void> submitReport({
    required String jobId,
    String? targetUserId,
    required String reason,
  }) async {
    await _client.post('/live-jobs/report', body: {
      'jobId': jobId,
      if (targetUserId != null) 'targetUserId': targetUserId,
      'reason': reason,
    });
  }

  @override
  Future<void> blockUser({required String jobId, String? targetUserId}) async {
    await _client.post('/live-jobs/$jobId/block', body: {
      if (targetUserId != null) 'targetUserId': targetUserId,
    });
  }

  @override
  Future<List<BlockedLiveJobsUser>> fetchBlockedUsers() async {
    final list = _asList(_data(await _client.get('/live-jobs/blocked-users')));
    return list
        .map((item) => BlockedLiveJobsUser(
              id: _string(item, 'id'),
              name: _string(item, 'name'),
              blockedAt: _dateTime(item['blockedAt']),
            ))
        .toList();
  }

  @override
  Future<void> unblockUser(String userId) async {
    await _client.post('/live-jobs/blocked-users/$userId/unblock');
  }

  LiveJob _liveJob(dynamic value) {
    final data = _asMap(value);
    final createdAt = _dateTime(data['createdAt']);
    final startDate = _dateTime(data['startDate']);
    final duration = _integer(data['durationDays']);
    return LiveJob(
      id: _string(data, 'id'),
      jobCode: _string(data, 'jobCode'),
      title: _string(data, 'title'),
      categoryId: _string(data, 'categoryId'),
      category: _string(data, 'category'),
      customCategory: _nullableString(data['customCategory']),
      description: _string(data, 'description'),
      fullDetails: _string(data, 'fullDetails'),
      experiencePreferred: _string(data, 'experiencePreferred'),
      clientName: _string(data, 'clientName'),
      clientInitials: _string(data, 'clientInitials'),
      isClientVerified: data['clientVerified'] == true,
      clientJobsPosted: _integer(data['clientJobsPosted']),
      clientRating: _nullableDouble(data['clientRating']),
      area: _string(data, 'area'),
      city: _string(data, 'city'),
      pincode: _nullableString(data['pincode']) ?? '',
      landmarkNote: _string(data, 'landmarkNote'),
      distanceKm: _nullableDouble(data['distanceKm']),
      latitude: _nullableDouble(data['latitude']),
      longitude: _nullableDouble(data['longitude']),
      expiresAt: data['expiresAt'] == null
          ? null
          : DateTime.tryParse(data['expiresAt'] as String)?.toLocal(),
      promotionalAccess: data['promotionalAccess'] == true,
      dailyRateInr: _integer(data['dailyRateInr']),
      durationDays: duration,
      totalVacancies: _integer(data['totalVacancies']),
      acceptedCount: _integer(data['acceptedCount']),
      status: _jobStatus(_string(data, 'status')),
      startDate: startDate,
      createdAt: createdAt,
      postedAgoLabel: _relativeTime(createdAt),
      postedDateLabel: 'Posted ${_shortDate(createdAt)}',
      startDateLabel: _shortDate(startDate),
      dateRangeLabel:
          '${_shortDate(startDate)} – ${_shortDate(startDate.add(Duration(days: duration - 1)))}',
      workingHoursLabel: _string(data, 'workingHours'),
      isOwner: data['viewerIsOwner'] == true,
    );
  }

  JobApplicant _applicant(Map<String, dynamic> data, String jobId) {
    return JobApplicant(
      id: _string(data, 'id'),
      jobId: _string(data, 'jobId', fallback: jobId),
      name: _string(data, 'name'),
      initials: _string(data, 'initials'),
      isVerified: data['verified'] == true,
      primarySkill: _nullableString(data['primarySkill']),
      experienceYears: _nullableInteger(data['experienceYears']),
      rating: _nullableDouble(data['rating']),
      distanceKm: _nullableDouble(data['distanceKm']),
      acceptedAt: _dateTime(data['acceptedAt']),
      jobsCompleted: _nullableInteger(data['jobsCompleted']),
      bio: _nullableString(data['bio']),
      skills: _asList(data['skills']).map((item) => item.toString()).toList(),
    );
  }

  WorkerWorkItem _workItem(Map<String, dynamic> data) {
    final startDate = _dateTime(data['startDate']);
    final status = _assignmentStatus(_string(data, 'status'));
    return WorkerWorkItem(
      id: _string(data, 'id'),
      jobId: _string(data, 'jobId'),
      title: _string(data, 'title'),
      dailyRateInr: _integer(data['dailyRateInr']),
      totalDays: _integer(data['totalDays']),
      clientName: _string(data, 'clientName'),
      clientMobile: _nullableString(data['clientMobile']),
      locationLabel: _string(data, 'locationLabel'),
      locationAddress: _string(data, 'locationAddress'),
      status: status,
      badgeLabel: _assignmentBadge(status, startDate),
      paymentStatus: ClientPaymentStatus.notTracked,
      startDate: startDate,
    );
  }
}

class UnconfiguredLiveJobsHttpClient implements LiveJobsHttpClient {
  const UnconfiguredLiveJobsHttpClient();

  @override
  Future<Map<String, dynamic>> get(String path,
      {Map<String, String>? queryParams}) {
    throw StateError('The Live Work API client has not been configured.');
  }

  @override
  Future<Map<String, dynamic>> post(
    String path, {
    Map<String, dynamic>? body,
    String? idempotencyKey,
  }) {
    throw StateError('The Live Work API client has not been configured.');
  }
}

dynamic _data(Map<String, dynamic> response) {
  if (response['success'] == false) {
    throw StateError(
        _nullableString(response['message']) ?? 'Live Work request failed.');
  }
  if (!response.containsKey('data')) {
    throw const FormatException('Live Work response is missing data.');
  }
  return response['data'];
}

Map<String, dynamic> _asMap(dynamic value) {
  if (value is Map<String, dynamic>) return value;
  throw const FormatException(
      'Live Work response has an invalid object shape.');
}

List<dynamic> _asList(dynamic value) {
  if (value is List<dynamic>) return value;
  throw const FormatException('Live Work response has an invalid list shape.');
}

String _string(Map<String, dynamic> data, String key, {String? fallback}) {
  final value = data[key];
  if (value is String) return value;
  if (fallback != null) return fallback;
  throw FormatException('Live Work response is missing "$key".');
}

String? _nullableString(dynamic value) => value is String ? value : null;

int _integer(dynamic value) {
  if (value is num) return value.toInt();
  throw const FormatException('Live Work response has an invalid number.');
}

int? _nullableInteger(dynamic value) => value is num ? value.toInt() : null;

double? _nullableDouble(dynamic value) =>
    value is num ? value.toDouble() : null;

DateTime _dateTime(dynamic value) {
  if (value is String) return DateTime.parse(value).toLocal();
  throw const FormatException('Live Work response has an invalid date.');
}

LiveJobStatus _jobStatus(String value) => switch (value.toUpperCase()) {
      'OPEN' => LiveJobStatus.acceptingWorkers,
      'PARTIALLY_FILLED' => LiveJobStatus.partiallyFilled,
      'FULLY_FILLED' => LiveJobStatus.fullyFilled,
      'IN_PROGRESS' => LiveJobStatus.inProgress,
      'COMPLETED' => LiveJobStatus.completed,
      'CANCELLED' => LiveJobStatus.cancelled,
      'EXPIRED' => LiveJobStatus.expired,
      _ => throw FormatException('Unknown Live Work status: $value'),
    };

WorkerAssignmentStatus _assignmentStatus(String value) =>
    switch (value.toUpperCase()) {
      'UPCOMING' => WorkerAssignmentStatus.upcoming,
      'IN_PROGRESS' => WorkerAssignmentStatus.inProgress,
      'COMPLETED' => WorkerAssignmentStatus.completed,
      _ => throw FormatException('Unknown work assignment status: $value'),
    };

String _assignmentBadge(WorkerAssignmentStatus status, DateTime startDate) =>
    switch (status) {
      WorkerAssignmentStatus.upcoming => 'Upcoming • ${_shortDate(startDate)}',
      WorkerAssignmentStatus.inProgress => 'In Progress',
      WorkerAssignmentStatus.completed => 'Completed',
    };

String _shortDate(DateTime date) {
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  return '${date.day} ${months[date.month - 1]}';
}

String _dateOnly(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

String _relativeTime(DateTime time) {
  final elapsed = DateTime.now().difference(time);
  if (elapsed.isNegative || elapsed.inMinutes < 1) return 'Just now';
  if (elapsed.inHours < 1) return '${elapsed.inMinutes}m ago';
  if (elapsed.inDays < 1) return '${elapsed.inHours}h ago';
  if (elapsed.inDays < 7) return '${elapsed.inDays}d ago';
  return _shortDate(time);
}
