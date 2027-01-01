enum LiveJobStatus {
  acceptingWorkers,
  partiallyFilled,
  fullyFilled,
  inProgress,
  completed,
  cancelled,
  expired,
}

enum WorkerAssignmentStatus {
  upcoming,
  inProgress,
  completed,
}

enum ClientPaymentStatus {
  notTracked,
}

enum InvoiceStatus {
  due,
  paid,
}

class LiveJobsViewerLocation {
  final double latitude;
  final double longitude;
  final String label;

  const LiveJobsViewerLocation({
    required this.latitude,
    required this.longitude,
    required this.label,
  });
}

class LiveJobPostingAccess {
  const LiveJobPostingAccess({
    this.freeEnabled = true,
    this.liveJobPrice,
    this.subscriptionRequired = false,
    this.offerEnabled = false,
    this.offerType,
    this.offerValue,
    this.offerStartDate,
    this.offerEndDate,
  });

  factory LiveJobPostingAccess.fromJson(Map<String, dynamic> json) {
    final startDate = _validatedDate(json['offerStartDate']);
    final endDate = _validatedDate(json['offerEndDate']);
    if (startDate != null &&
        endDate != null &&
        DateTime.parse(endDate).isBefore(DateTime.parse(startDate))) {
      throw const FormatException(
          'Live Work offer end date precedes start date.');
    }
    return LiveJobPostingAccess(
      freeEnabled: json['freeEnabled'] as bool? ?? false,
      liveJobPrice: (json['liveJobPrice'] as num?)?.toInt(),
      subscriptionRequired: json['subscriptionRequired'] as bool? ?? false,
      offerEnabled: json['offerEnabled'] as bool? ?? false,
      offerType: json['offerType'] as String?,
      offerValue: (json['offerValue'] as num?)?.toInt(),
      offerStartDate: startDate,
      offerEndDate: endDate,
    );
  }

  final bool freeEnabled;
  final int? liveJobPrice;
  final bool subscriptionRequired;
  final bool offerEnabled;
  final String? offerType;
  final int? offerValue;
  final String? offerStartDate;
  final String? offerEndDate;

  bool get promotionalAccessActive {
    if (!offerEnabled || offerType?.toUpperCase() != 'FREE_ACCESS') {
      return false;
    }
    final today = DateTime.now();
    final start = DateTime.tryParse(offerStartDate ?? '');
    final end = DateTime.tryParse(offerEndDate ?? '');
    final currentDate = DateTime(today.year, today.month, today.day);
    final startDate =
        start == null ? null : DateTime(start.year, start.month, start.day);
    final endDate = end == null ? null : DateTime(end.year, end.month, end.day);
    return (startDate == null || !currentDate.isBefore(startDate)) &&
        (endDate == null || !currentDate.isAfter(endDate));
  }

  static String? _validatedDate(Object? value) {
    if (value == null || value == '') return null;
    if (value is! String || DateTime.tryParse(value) == null) {
      throw const FormatException('Live Work offer date is invalid.');
    }
    return value;
  }
}

class LiveJobCategory {
  final String id;
  final String name;

  const LiveJobCategory({required this.id, required this.name});
}

class LiveJob {
  final String id;
  final String jobCode;
  final String title;
  final String categoryId;
  final String category;
  final String? customCategory;
  final String description;
  final String fullDetails;
  final String experiencePreferred;
  final String clientName;
  final String clientInitials;
  final bool isClientVerified;
  final int clientJobsPosted;
  final double? clientRating;
  final String area;
  final String city;
  final String pincode;
  final String landmarkNote;
  final double? distanceKm;
  final double? latitude;
  final double? longitude;
  final DateTime? expiresAt;
  final bool promotionalAccess;
  final int dailyRateInr;
  final int durationDays;
  final int totalVacancies;
  final int acceptedCount;
  final LiveJobStatus status;
  final DateTime startDate;
  final DateTime createdAt;
  final String postedAgoLabel;
  final String postedDateLabel;
  final String startDateLabel;
  final String dateRangeLabel;
  final String workingHoursLabel;
  final bool isOwner;

  const LiveJob({
    required this.id,
    required this.jobCode,
    required this.title,
    required this.categoryId,
    required this.category,
    this.customCategory,
    required this.description,
    required this.fullDetails,
    required this.experiencePreferred,
    required this.clientName,
    required this.clientInitials,
    required this.isClientVerified,
    required this.clientJobsPosted,
    required this.clientRating,
    required this.area,
    required this.city,
    required this.pincode,
    required this.landmarkNote,
    required this.distanceKm,
    required this.latitude,
    required this.longitude,
    this.expiresAt,
    this.promotionalAccess = false,
    required this.dailyRateInr,
    required this.durationDays,
    required this.totalVacancies,
    required this.acceptedCount,
    required this.status,
    required this.startDate,
    required this.createdAt,
    required this.postedAgoLabel,
    required this.postedDateLabel,
    required this.startDateLabel,
    required this.dateRangeLabel,
    required this.workingHoursLabel,
    this.isOwner = false,
  });

  int get remainingVacancies =>
      (totalVacancies - acceptedCount).clamp(0, totalVacancies);
  int get estTotalEarningsInr => dailyRateInr * durationDays;
  bool get isFullyFilled =>
      status == LiveJobStatus.fullyFilled ||
      status == LiveJobStatus.inProgress ||
      status == LiveJobStatus.completed ||
      remainingVacancies == 0;
}

class BlockedLiveJobsUser {
  const BlockedLiveJobsUser({
    required this.id,
    required this.name,
    required this.blockedAt,
  });

  final String id;
  final String name;
  final DateTime blockedAt;
}

class MyPostedJobsSummary {
  final List<LiveJob> jobs;
  final int totalPosted;
  final int activeJobs;
  final int workersAccepted;
  final int completedJobs;

  const MyPostedJobsSummary({
    required this.jobs,
    required this.totalPosted,
    required this.activeJobs,
    required this.workersAccepted,
    required this.completedJobs,
  });
}

class JobApplicant {
  final String id;
  final String jobId;
  final String name;
  final String initials;
  final bool isVerified;
  final String? primarySkill;
  final int? experienceYears;
  final double? rating;
  final double? distanceKm;
  final DateTime acceptedAt;
  final int? jobsCompleted;
  final String? bio;
  final List<String> skills;

  const JobApplicant({
    required this.id,
    required this.jobId,
    required this.name,
    required this.initials,
    required this.isVerified,
    required this.primarySkill,
    required this.experienceYears,
    required this.rating,
    required this.distanceKm,
    required this.acceptedAt,
    required this.jobsCompleted,
    required this.bio,
    required this.skills,
  });

  String get acceptedAtLabel {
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
    return 'Accepted ${acceptedAt.day} ${months[acceptedAt.month - 1]}';
  }
}

class WorkerWorkItem {
  final String id;
  final String jobId;
  final String title;
  final int dailyRateInr;
  final int totalDays;
  final String clientName;
  final String? clientMobile;
  final String locationLabel;
  final String locationAddress;
  final WorkerAssignmentStatus status;
  final String badgeLabel;
  final ClientPaymentStatus paymentStatus;
  final DateTime startDate;

  const WorkerWorkItem({
    required this.id,
    required this.jobId,
    required this.title,
    required this.dailyRateInr,
    required this.totalDays,
    required this.clientName,
    required this.clientMobile,
    required this.locationLabel,
    required this.locationAddress,
    required this.status,
    required this.badgeLabel,
    required this.paymentStatus,
    required this.startDate,
  });

  int get totalAmountInr => dailyRateInr * totalDays;
}

class WorkerEarningsSummary {
  final List<WorkerWorkItem> workItems;
  final int totalEstimatedInr;
  final int completedEstimatedInr;
  final int upcomingEstimatedInr;
  final int averageDailyRateInr;

  const WorkerEarningsSummary({
    required this.workItems,
    required this.totalEstimatedInr,
    required this.completedEstimatedInr,
    required this.upcomingEstimatedInr,
    required this.averageDailyRateInr,
  });
}

class BillingInvoice {
  final String invoiceId;
  final String periodAndMeta;
  final int amountInr;
  final InvoiceStatus status;

  const BillingInvoice({
    required this.invoiceId,
    required this.periodAndMeta,
    required this.amountInr,
    required this.status,
  });
}

class WorkerBillingSummary {
  final bool billingConfigured;
  final int outstandingBalanceInr;
  final String? dueDateLabel;
  final int jobsCompleted;
  final int freeAllowanceUsed;
  final int? freeAllowanceTotal;
  final int totalChargesInr;
  final int amountPaidInr;
  final List<BillingInvoice> invoices;

  const WorkerBillingSummary({
    required this.billingConfigured,
    required this.outstandingBalanceInr,
    required this.dueDateLabel,
    required this.jobsCompleted,
    required this.freeAllowanceUsed,
    required this.freeAllowanceTotal,
    required this.totalChargesInr,
    required this.amountPaidInr,
    required this.invoices,
  });
}

class LiveJobNotification {
  final String id;
  final String title;
  final String body;
  final String timeAgo;
  final bool isUnread;

  const LiveJobNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.timeAgo,
    required this.isUnread,
  });
}

class CreateLiveJobRequest {
  final String title;
  final String categoryId;
  final String? customCategory;
  final String description;
  final String experiencePreferred;
  final int dailyRateInr;
  final int durationDays;
  final int workersNeeded;
  final DateTime startDate;
  final String workingHours;
  final String area;
  final String city;
  final String pincode;
  final String landmarkNote;
  final double? latitude;
  final double? longitude;
  final DateTime? expiresAt;

  const CreateLiveJobRequest({
    required this.title,
    required this.categoryId,
    this.customCategory,
    required this.description,
    required this.experiencePreferred,
    required this.dailyRateInr,
    required this.durationDays,
    required this.workersNeeded,
    required this.startDate,
    required this.workingHours,
    required this.area,
    required this.city,
    required this.pincode,
    required this.landmarkNote,
    this.latitude,
    this.longitude,
    this.expiresAt,
  });
}
