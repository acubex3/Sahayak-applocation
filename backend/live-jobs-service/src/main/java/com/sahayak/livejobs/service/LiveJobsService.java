package com.sahayak.livejobs.service;

import com.sahayak.common.error.ApiException;
import com.sahayak.livejobs.client.AuthProfileClient;
import com.sahayak.livejobs.client.AuthProfileClient.LiveJobsProfile;
import com.sahayak.livejobs.client.CatalogueClient;
import com.sahayak.livejobs.client.CatalogueClient.SahayakProfile;
import com.sahayak.livejobs.domain.AssignmentStatus;
import com.sahayak.livejobs.domain.JobCategory;
import com.sahayak.livejobs.domain.LiveJob;
import com.sahayak.livejobs.domain.LiveJobBlock;
import com.sahayak.livejobs.domain.LiveJobAssignment;
import com.sahayak.livejobs.domain.LiveJobNotification;
import com.sahayak.livejobs.domain.LiveJobReport;
import com.sahayak.livejobs.domain.LiveJobStatus;
import com.sahayak.livejobs.repository.JobCategoryRepository;
import com.sahayak.livejobs.repository.LiveJobAssignmentRepository;
import com.sahayak.livejobs.repository.LiveJobBlockRepository;
import com.sahayak.livejobs.repository.LiveJobNotificationRepository;
import com.sahayak.livejobs.repository.LiveJobRepository;
import com.sahayak.livejobs.repository.LiveJobReportRepository;
import com.sahayak.livejobs.security.AuthUser;
import com.sahayak.livejobs.web.dto.LiveJobDtos.ApplicantDto;
import com.sahayak.livejobs.web.dto.LiveJobDtos.BillingDto;
import com.sahayak.livejobs.web.dto.LiveJobDtos.BlockedUserDto;
import com.sahayak.livejobs.web.dto.LiveJobDtos.CategoryDto;
import com.sahayak.livejobs.web.dto.LiveJobDtos.CreateJobRequest;
import com.sahayak.livejobs.web.dto.LiveJobDtos.EarningsDto;
import com.sahayak.livejobs.web.dto.LiveJobDtos.LiveJobDto;
import com.sahayak.livejobs.web.dto.LiveJobDtos.MyPostedJobsDto;
import com.sahayak.livejobs.web.dto.LiveJobDtos.NotificationDto;
import com.sahayak.livejobs.web.dto.LiveJobDtos.ReportReceipt;
import com.sahayak.livejobs.web.dto.LiveJobDtos.ReportRequest;
import com.sahayak.livejobs.web.dto.LiveJobDtos.WorkItemDto;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.util.StringUtils;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.time.Clock;
import java.time.Instant;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.HashSet;
import java.util.List;
import java.util.Set;
import java.util.Map;
import java.util.UUID;
import java.util.function.Function;
import java.util.stream.Collectors;

@Service
@Transactional
public class LiveJobsService {

    private static final int MAX_DISCOVERY_RESULTS = 100;
    private final LiveJobRepository jobs;
    private final JobCategoryRepository categories;
    private final LiveJobAssignmentRepository assignments;
    private final LiveJobNotificationRepository notifications;
    private final LiveJobReportRepository reports;
    private final LiveJobBlockRepository blocks;
    private final AuthProfileClient authProfiles;
    private final CatalogueClient catalogue;
    private final LiveJobAccessGuard accessGuard;
    private final Clock clock;

    public LiveJobsService(LiveJobRepository jobs, JobCategoryRepository categories,
                           LiveJobAssignmentRepository assignments,
                           LiveJobNotificationRepository notifications,
                           LiveJobReportRepository reports, LiveJobBlockRepository blocks,
                           AuthProfileClient authProfiles,
                           CatalogueClient catalogue, LiveJobAccessGuard accessGuard, Clock clock) {
        this.jobs = jobs;
        this.categories = categories;
        this.assignments = assignments;
        this.notifications = notifications;
        this.reports = reports;
        this.blocks = blocks;
        this.authProfiles = authProfiles;
        this.catalogue = catalogue;
        this.accessGuard = accessGuard;
        this.clock = clock;
    }

    @Transactional(readOnly = true)
    public List<CategoryDto> categories() {
        return categories.findByActiveTrueOrderBySortOrderAsc().stream()
                .map(category -> new CategoryDto(category.getId(), category.getName()))
                .toList();
    }

    @Transactional(readOnly = true)
    public List<LiveJobDto> discover(String search, String filter, int radiusKm, Double lat, Double lng) {
        return discover(null, search, filter, radiusKm, lat, lng);
    }

    @Transactional(readOnly = true)
    public List<LiveJobDto> discover(AuthUser viewer, String search, String filter, int radiusKm,
                                     Double lat, Double lng) {
        validateCoordinates(lat, lng);
        if (radiusKm < 1 || radiusKm > 500) {
            throw ApiException.badRequest("Search radius must be between 1 and 500 km");
        }
        String normalizedFilter = normalizeFilter(filter);
        int effectiveRadius = "NEARBY".equals(normalizedFilter) ? Math.min(radiusKm, 20) : radiusKm;
        List<LiveJob> found = jobs.discover(
                LocalDate.now(clock),
                clock.instant(),
                StringUtils.hasText(search) ? search.trim() : null,
                "ONE_DAY".equals(normalizedFilter) || "MULTIPLE_DAYS".equals(normalizedFilter)
                        ? normalizedFilter : null,
                lat, lng, effectiveRadius, MAX_DISCOVERY_RESULTS);
        Set<UUID> blockedUsers = viewer == null ? Set.of() : relatedBlockedUsers(viewer.id());
        return found.stream()
                .filter(job -> !blockedUsers.contains(job.getClientId()))
                .filter(job -> job.getAcceptedCount() < job.getTotalVacancies())
                .map(job -> toJobDto(job, lat, lng, displayStatus(job), false,
                        viewer != null && viewer.id().equals(job.getClientId())))
                .sorted((a, b) -> compareDistance(a.distanceKm(), b.distanceKm()))
                .toList();
    }

    @Transactional(readOnly = true)
    public LiveJobDto getJob(UUID id, Double lat, Double lng) {
        return getJob(null, id, lat, lng);
    }

    @Transactional(readOnly = true)
    public LiveJobDto getJob(AuthUser viewer, UUID id, Double lat, Double lng) {
        validateCoordinates(lat, lng);
        LiveJob job = jobs.findById(id).orElseThrow(() -> ApiException.notFound("Live Work not found"));
        if (viewer != null && relatedBlockedUsers(viewer.id()).contains(job.getClientId())) {
            throw ApiException.notFound("Live Work not found");
        }
        return toJobDto(job, lat, lng, displayStatus(job), false,
                viewer != null && viewer.id().equals(job.getClientId()));
    }

    public LiveJobDto create(AuthUser user, CreateJobRequest request) {
        requireAuthenticated(user);
        validateCoordinates(request.latitude(), request.longitude());
        LocalDate today = LocalDate.now(clock);
        if (!request.startDate().isAfter(today)) {
            throw ApiException.badRequest("Start date must be in the future");
        }
        if (request.expiresAt() != null && !request.expiresAt().isAfter(clock.instant())) {
            throw ApiException.badRequest("Live Work expiry must be in the future");
        }
        JobCategory category = categories.findByIdAndActiveTrue(request.categoryId())
                .orElseThrow(() -> ApiException.badRequest("Choose an available work category"));
        String customCategory = normalizeCustomCategory(request.categoryId(), request.customCategory());
        LiveJobsProfile profile = authProfiles.getProfile(user.id());
        if (!"CUSTOMER".equals(profile.role()) && !"SAHAYAK".equals(profile.role())) {
            throw new ApiException(HttpStatus.FORBIDDEN, "Only signed-in customers or Sahayaks can post work");
        }
        boolean promotionalAccess = accessGuard.requireCanPost(user.id());
        String clientName = cleanName(profile.name());
        Instant now = clock.instant();
        String jobCode = "JOB-" + jobs.nextReferenceNumber();
        LiveJob job = LiveJob.createWithCustomCategory(
                jobCode,
                request.title().trim(),
                category.getId(),
                category.getName(),
                customCategory,
                request.description().trim(),
                request.experiencePreferred().trim(),
                user.id(),
                clientName,
                clean(profile.mobile()),
                profile.mobileVerified(),
                request.area().trim(),
                request.city().trim(),
                clean(request.pincode()),
                clean(request.landmarkNote()),
                request.latitude(),
                request.longitude(),
                request.dailyRateInr(),
                request.durationDays(),
                request.workersNeeded(),
                request.startDate(),
                request.workingHours().trim(),
                request.expiresAt(),
                now);
        if (promotionalAccess) {
            job.markPromotionalAccess();
        }
        jobs.save(job);
        return toJobDto(job, request.latitude(), request.longitude(), job.getStatus(), true, true);
    }

    @Transactional(readOnly = true)
    public MyPostedJobsDto myPostedJobs(AuthUser user) {
        requireLiveJobsMember(user);
        List<LiveJob> ownJobs = jobs.findByClientIdOrderByCreatedAtDesc(user.id());
        List<LiveJobDto> results = new ArrayList<>(ownJobs.size());
        long accepted = 0;
        long completed = 0;
        long active = 0;
        for (LiveJob job : ownJobs) {
            LiveJobStatus status = displayStatus(job);
            accepted += job.getAcceptedCount();
            if (status == LiveJobStatus.COMPLETED) {
                completed++;
            } else if (status != LiveJobStatus.CANCELLED) {
                active++;
            }
            results.add(toJobDto(job, null, null, status, true, true));
        }
        return new MyPostedJobsDto(results, ownJobs.size(), active, accepted, completed);
    }

    @Transactional(readOnly = true)
    public List<ApplicantDto> applicants(AuthUser user, UUID jobId) {
        requireLiveJobsMember(user);
        LiveJob job = ownedJob(user, jobId);
        List<LiveJobAssignment> acceptedWorkers = assignments.findByJobIdOrderByAcceptedAtAsc(jobId);
        Set<UUID> blockedUsers = relatedBlockedUsers(user.id());
        List<ApplicantDto> result = new ArrayList<>(acceptedWorkers.size());
        for (LiveJobAssignment assignment : acceptedWorkers) {
            if (blockedUsers.contains(assignment.getWorkerId())) {
                continue;
            }
            SahayakProfile profile = catalogue.findSahayak(assignment.getWorkerId().toString()).orElse(null);
            if (profile == null || profile.summary() == null) {
                result.add(new ApplicantDto(
                        assignment.getWorkerId(), jobId, assignment.getWorkerName(),
                        initials(assignment.getWorkerName()), assignment.isWorkerVerified(),
                        null, null, null, assignment.getDistanceKm(), assignment.getAcceptedAt(),
                        null, null, List.of()));
                continue;
            }
            var summary = profile.summary();
            BigDecimal rating = summary.reviewCount() == 0 ? null : summary.rating();
            result.add(new ApplicantDto(
                    assignment.getWorkerId(), jobId, assignment.getWorkerName(),
                    initials(assignment.getWorkerName()), summary.verified(),
                    firstNonBlank(summary.shortTitle(), summary.title()), summary.experienceYears(),
                    rating, assignment.getDistanceKm(), assignment.getAcceptedAt(),
                    summary.jobsDone(), profile.about(), profile.skills() == null ? List.of() : profile.skills()));
        }
        return result;
    }

    public WorkItemDto accept(AuthUser user, UUID jobId) {
        requireLiveJobsMember(user);
        LiveJob job = jobs.findForUpdate(jobId)
                .orElseThrow(() -> ApiException.notFound("Live Work not found"));
        Instant now = clock.instant();
        if (job.getClientId().equals(user.id())) {
            throw new ApiException(HttpStatus.FORBIDDEN, "You cannot accept your own work");
        }
        if (blocks.existsBetween(user.id(), job.getClientId())) {
            throw new ApiException(HttpStatus.FORBIDDEN,
                    "You cannot interact with a user blocked by either account");
        }
        if (job.getStatus() == LiveJobStatus.CANCELLED || job.getStatus() == LiveJobStatus.COMPLETED
                || job.getStatus() == LiveJobStatus.IN_PROGRESS || job.getStatus() == LiveJobStatus.EXPIRED
                || (job.getExpiresAt() != null && !job.getExpiresAt().isAfter(now))
                || !job.getStartDate().isAfter(LocalDate.now(clock))) {
            throw ApiException.conflict("This work is no longer accepting workers");
        }
        if (assignments.existsByJobIdAndWorkerId(jobId, user.id())) {
            throw ApiException.conflict("You have already accepted this work");
        }
        if (job.getAcceptedCount() >= job.getTotalVacancies()) {
            throw ApiException.conflict("All positions for this work have been filled");
        }
        LiveJobsProfile profile = authProfiles.getProfile(user.id());
        requireLiveJobsProfile(profile);
        Double distance = distanceKm(job.getLatitude(), job.getLongitude(),
                profile.latitude(), profile.longitude());
        accessGuard.requireCanAccept(user.id());
        LiveJobAssignment assignment = LiveJobAssignment.accept(
                jobId, user.id(), cleanName(profile.name()), profile.mobileVerified(), distance, now);
        job.acceptWorker(now);
        assignments.save(assignment);
        notifications.save(LiveJobNotification.create(job.getClientId(), jobId, "Work Accepted",
                cleanName(profile.name()) + " accepted \"" + job.getTitle() + "\".", now));
        return toWorkItem(assignment, job, now);
    }

    public LiveJobDto cancel(AuthUser user, UUID jobId) {
        requireLiveJobsMember(user);
        LiveJob job = ownedJobForUpdate(user, jobId);
        if (job.getStatus() == LiveJobStatus.CANCELLED || job.getStatus() == LiveJobStatus.COMPLETED) {
            throw ApiException.conflict("This work is already closed");
        }
        if (!job.getStartDate().isAfter(LocalDate.now(clock))) {
            throw ApiException.conflict("Work cannot be cancelled after its start date");
        }
        Instant now = clock.instant();
        job.cancel(now);
        for (LiveJobAssignment assignment : assignments.findByJobIdOrderByAcceptedAtAsc(jobId)) {
            notifications.save(LiveJobNotification.create(assignment.getWorkerId(), jobId,
                    "Work Cancelled", "Your work \"" + job.getTitle() + "\" was cancelled by the client.", now));
        }
        return toJobDto(job, null, null, job.getStatus(), true, true);
    }

    @Transactional(readOnly = true)
    public List<WorkItemDto> myWork(AuthUser user) {
        requireLiveJobsMember(user);
        List<LiveJobAssignment> workerAssignments = assignments.findByWorkerIdOrderByAcceptedAtDesc(user.id());
        Map<UUID, LiveJob> jobsById = jobs.findAllById(workerAssignments.stream()
                        .map(LiveJobAssignment::getJobId).distinct().toList())
                .stream().collect(Collectors.toMap(LiveJob::getId, Function.identity()));
        Instant now = clock.instant();
        return workerAssignments.stream().map(assignment -> {
            LiveJob job = jobsById.get(assignment.getJobId());
            if (job == null) {
                throw ApiException.notFound("The assigned work is no longer available");
            }
            return toWorkItem(assignment, job, now);
        }).toList();
    }

    public WorkItemDto complete(AuthUser user, UUID assignmentId) {
        requireLiveJobsMember(user);
        LiveJobAssignment assignment = assignments.findForUpdate(assignmentId)
                .orElseThrow(() -> ApiException.notFound("Work assignment not found"));
        if (!assignment.getWorkerId().equals(user.id())) {
            throw new ApiException(HttpStatus.FORBIDDEN, "This assignment does not belong to you");
        }
        LiveJob job = jobs.findForUpdate(assignment.getJobId())
                .orElseThrow(() -> ApiException.notFound("Live Work not found"));
        if (assignment.getStatus() == AssignmentStatus.COMPLETED) {
            return toWorkItem(assignment, job, clock.instant());
        }
        if (job.getStartDate().isAfter(LocalDate.now(clock))) {
            throw ApiException.conflict("This assignment has not started yet");
        }
        Instant now = clock.instant();
        assignment.complete(now);
        long completedCount = assignments.countByJobIdAndStatus(job.getId(), AssignmentStatus.COMPLETED);
        if (completedCount >= job.getAcceptedCount()) {
            job.markCompleted(now);
        } else {
            job.markInProgress(now);
        }
        notifications.save(LiveJobNotification.create(job.getClientId(), job.getId(), "Work marked completed",
                assignment.getWorkerName() + " marked \"" + job.getTitle() + "\" as completed.", now));
        return toWorkItem(assignment, job, now);
    }

    @Transactional(readOnly = true)
    public EarningsDto earnings(AuthUser user) {
        List<WorkItemDto> items = myWork(user);
        long total = 0;
        long completed = 0;
        long dailyRates = 0;
        int count = 0;
        for (WorkItemDto item : items) {
            long amount = (long) item.dailyRateInr() * item.totalDays();
            total += amount;
            dailyRates += item.dailyRateInr();
            count++;
            if (item.status() == AssignmentStatus.COMPLETED) {
                completed += amount;
            }
        }
        return new EarningsDto(items, total, completed, total - completed,
                count == 0 ? 0 : (int) (dailyRates / count));
    }

    @Transactional(readOnly = true)
    public BillingDto billing(AuthUser user) {
        requirePartner(user);
        long completed = assignments.countByWorkerIdAndStatus(user.id(), AssignmentStatus.COMPLETED);
        return new BillingDto(false, 0, null, completed, 0, null, 0, 0, List.of());
    }

    @Transactional(readOnly = true)
    public List<NotificationDto> notifications(AuthUser user) {
        requireAuthenticated(user);
        return notifications.findTop100ByUserIdOrderByCreatedAtDesc(user.id()).stream()
                .map(item -> new NotificationDto(item.getId(), item.getJobId(),
                        displayNotificationTitle(item.getTitle()),
                        displayNotificationBody(item.getBody()), item.getCreatedAt(), !item.isRead()))
                .toList();
    }

    public int markNotificationsRead(AuthUser user) {
        requireAuthenticated(user);
        return notifications.markAllRead(user.id());
    }

    public void markNotificationRead(AuthUser user, UUID notificationId) {
        requireAuthenticated(user);
        LiveJobNotification notification = notifications.findByIdAndUserId(notificationId, user.id())
                .orElseThrow(() -> ApiException.notFound("Notification not found"));
        notification.markRead();
    }

    public void deleteNotification(AuthUser user, UUID notificationId) {
        requireAuthenticated(user);
        LiveJobNotification notification = notifications.findByIdAndUserId(notificationId, user.id())
                .orElseThrow(() -> ApiException.notFound("Notification not found"));
        notifications.delete(notification);
    }

    public int clearNotifications(AuthUser user) {
        requireAuthenticated(user);
        return notifications.deleteByUserId(user.id());
    }

    public ReportReceipt report(AuthUser user, ReportRequest request) {
        requireAuthenticated(user);
        LiveJob job = jobs.findById(request.jobId())
                .orElseThrow(() -> ApiException.notFound("Live Work not found"));
        UUID targetUserId = request.targetUserId() == null
                ? job.getClientId() : request.targetUserId();
        if (!targetUserId.equals(job.getClientId())
                && !assignments.existsByJobIdAndWorkerId(job.getId(), targetUserId)) {
            throw ApiException.badRequest("The reported user is not associated with this work");
        }
        Instant now = clock.instant();
        LiveJobReport report = reports.save(LiveJobReport.create(
                user.id(), targetUserId, job.getId(), request.reason().trim(), now));
        return new ReportReceipt(report.getId(), report.getCreatedAt());
    }

    @Transactional(readOnly = true)
    public List<BlockedUserDto> blockedUsers(AuthUser user) {
        requireLiveJobsMember(user);
        return blocks.findByBlockerIdOrderByCreatedAtDesc(user.id()).stream()
                .map(block -> new BlockedUserDto(
                        block.getBlockedUserId(), block.getBlockedUserName(), block.getCreatedAt()))
                .toList();
    }

    public BlockedUserDto blockUser(AuthUser user, UUID jobId, UUID requestedTargetId) {
        requireLiveJobsMember(user);
        LiveJob job = jobs.findById(jobId)
                .orElseThrow(() -> ApiException.notFound("Live Work not found"));
        UUID targetId = requestedTargetId == null ? job.getClientId() : requestedTargetId;
        String targetName;
        if (targetId.equals(job.getClientId())) {
            targetName = job.getClientName();
        } else {
            if (!job.getClientId().equals(user.id())) {
                throw new ApiException(HttpStatus.FORBIDDEN,
                        "Only the work owner can block an accepted worker");
            }
            LiveJobAssignment assignment = assignments.findByJobIdAndWorkerId(jobId, targetId)
                    .orElseThrow(() -> ApiException.badRequest(
                            "The selected user is not associated with this work"));
            targetName = assignment.getWorkerName();
        }
        if (targetId.equals(user.id())) {
            throw ApiException.badRequest("You cannot block your own account");
        }

        LiveJobBlock block = blocks.findByBlockerIdAndBlockedUserId(user.id(), targetId)
                .orElseGet(() -> blocks.save(new LiveJobBlock(
                        user.id(), targetId, cleanName(targetName), clock.instant())));
        return new BlockedUserDto(
                block.getBlockedUserId(), block.getBlockedUserName(), block.getCreatedAt());
    }

    public void unblockUser(AuthUser user, UUID blockedUserId) {
        requireLiveJobsMember(user);
        LiveJobBlock block = blocks.findByBlockerIdAndBlockedUserId(user.id(), blockedUserId)
                .orElseThrow(() -> ApiException.notFound("Blocked user not found"));
        blocks.delete(block);
    }

    private Set<UUID> relatedBlockedUsers(UUID userId) {
        Set<UUID> related = new HashSet<>();
        blocks.findByBlockerId(userId).stream()
                .map(LiveJobBlock::getBlockedUserId)
                .forEach(related::add);
        blocks.findByBlockedUserId(userId).stream()
                .map(LiveJobBlock::getBlockerId)
                .forEach(related::add);
        return related;
    }

    private LiveJobDto toJobDto(LiveJob job, Double viewerLat, Double viewerLng, LiveJobStatus status,
                                boolean includePrivateLocation, boolean viewerIsOwner) {
        long jobsPosted = jobs.countByClientId(job.getClientId());
        String category = StringUtils.hasText(job.getCustomCategory())
                ? job.getCustomCategory()
                : "other".equalsIgnoreCase(job.getCategoryId()) ? "Other" : job.getCategoryName();
        return new LiveJobDto(
                job.getId(), job.getJobCode(), job.getTitle(), job.getCategoryId(), category,
                job.getDescription(), job.getDescription(), job.getExperiencePreferred(),
                job.getClientName(), initials(job.getClientName()), job.isClientVerified(), jobsPosted, null,
                includePrivateLocation ? job.getArea() : "",
                job.getCity(),
                includePrivateLocation ? job.getPincode() : "",
                includePrivateLocation ? job.getLandmarkNote() : "",
                distanceKm(job.getLatitude(), job.getLongitude(), viewerLat, viewerLng),
                roundCoordinate(job.getLatitude()), roundCoordinate(job.getLongitude()),
                job.getDailyRateInr(), job.getDurationDays(), job.getTotalVacancies(),
                job.getAcceptedCount(), status, job.getStartDate(), job.getWorkingHours(),
                job.getExpiresAt(), job.getCreatedAt(), job.isPromotionalAccess(), job.getCustomCategory(),
                viewerIsOwner);
    }

    private LiveJobStatus displayStatus(LiveJob job) {
        if (job.getExpiresAt() != null && !job.getExpiresAt().isAfter(clock.instant())
                && job.getStatus() != LiveJobStatus.CANCELLED
                && job.getStatus() != LiveJobStatus.COMPLETED) {
            job.markExpired(clock.instant());
            jobs.save(job);
            return LiveJobStatus.EXPIRED;
        }
        if (job.getStatus() == LiveJobStatus.CANCELLED || job.getStatus() == LiveJobStatus.COMPLETED
                || job.getStatus() == LiveJobStatus.EXPIRED) {
            return job.getStatus();
        }
        if (!job.getStartDate().isAfter(LocalDate.now(clock)) && job.getAcceptedCount() > 0) {
            long completed = assignments.countByJobIdAndStatus(job.getId(), AssignmentStatus.COMPLETED);
            return completed >= job.getAcceptedCount() ? LiveJobStatus.COMPLETED : LiveJobStatus.IN_PROGRESS;
        }
        return job.getStatus();
    }

    private WorkItemDto toWorkItem(LiveJobAssignment assignment, LiveJob job, Instant now) {
        AssignmentStatus status = assignment.getStatus();
        if (status == AssignmentStatus.UPCOMING && !job.getStartDate().isAfter(LocalDate.now(clock))) {
            status = AssignmentStatus.IN_PROGRESS;
        }
        return new WorkItemDto(assignment.getId(), job.getId(), job.getTitle(), job.getDailyRateInr(),
                job.getDurationDays(), job.getClientName(), job.getClientMobile(),
                job.getCity(), fullLocation(job),
                status, "NOT_TRACKED", job.getStartDate());
    }

    private static String fullLocation(LiveJob job) {
        return java.util.stream.Stream.of(
                        job.getArea(), job.getCity(), job.getPincode(), job.getLandmarkNote())
                .filter(StringUtils::hasText)
                .collect(Collectors.joining(", "));
    }

    private LiveJob ownedJob(AuthUser user, UUID jobId) {
        LiveJob job = jobs.findById(jobId).orElseThrow(() -> ApiException.notFound("Live Work not found"));
        if (!job.getClientId().equals(user.id())) {
            throw new ApiException(HttpStatus.FORBIDDEN, "You do not own this work");
        }
        return job;
    }

    private LiveJob ownedJobForUpdate(AuthUser user, UUID jobId) {
        LiveJob job = jobs.findForUpdate(jobId).orElseThrow(() -> ApiException.notFound("Live Work not found"));
        if (!job.getClientId().equals(user.id())) {
            throw new ApiException(HttpStatus.FORBIDDEN, "You do not own this work");
        }
        return job;
    }

    private static void requireAuthenticated(AuthUser user) {
        if (user == null) {
            throw ApiException.unauthorized("Please log in to continue");
        }
    }

    private static void requirePartner(AuthUser user) {
        requireAuthenticated(user);
        if (!user.isPartner()) {
            throw new ApiException(HttpStatus.FORBIDDEN, "Only approved Sahayaks can access this feature");
        }
    }

    private static void requireLiveJobsMember(AuthUser user) {
        requireAuthenticated(user);
        if (!user.isCustomer() && !user.isPartner()) {
            throw new ApiException(HttpStatus.FORBIDDEN, "Only signed-in users can use Live Work");
        }
    }

    private static void requireLiveJobsProfile(LiveJobsProfile profile) {
        if (!("CUSTOMER".equals(profile.role()) || "SAHAYAK".equals(profile.role()))
                || !profile.profileComplete()) {
            throw new ApiException(HttpStatus.FORBIDDEN, "Complete your account profile before using Live Work");
        }
    }

    private static void validateCoordinates(Double lat, Double lng) {
        if ((lat == null) != (lng == null)) {
            throw ApiException.badRequest("Latitude and longitude must be supplied together");
        }
        if (lat != null && (lat < -90 || lat > 90 || lng < -180 || lng > 180)) {
            throw ApiException.badRequest("Location coordinates are invalid");
        }
    }

    private static String normalizeFilter(String filter) {
        if (!StringUtils.hasText(filter) || "ALL".equalsIgnoreCase(filter)) {
            return null;
        }
        String normalized = filter.trim().replace('-', '_').replace(' ', '_').toUpperCase();
        if (!List.of("NEARBY", "ONE_DAY", "MULTIPLE_DAYS").contains(normalized)) {
            throw ApiException.badRequest("Unsupported Live Work filter");
        }
        return normalized;
    }

    private static int compareDistance(Double first, Double second) {
        if (first == null && second == null) return 0;
        if (first == null) return 1;
        if (second == null) return -1;
        return Double.compare(first, second);
    }

    private static Double distanceKm(Double lat1, Double lng1, Double lat2, Double lng2) {
        if (lat1 == null || lng1 == null || lat2 == null || lng2 == null) {
            return null;
        }
        double dLat = Math.toRadians(lat2 - lat1);
        double dLng = Math.toRadians(lng2 - lng1);
        double a = Math.sin(dLat / 2) * Math.sin(dLat / 2)
                + Math.cos(Math.toRadians(lat1)) * Math.cos(Math.toRadians(lat2))
                * Math.sin(dLng / 2) * Math.sin(dLng / 2);
        double km = 6371.0 * 2 * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a));
        return BigDecimal.valueOf(km).setScale(1, RoundingMode.HALF_UP).doubleValue();
    }

    private static Double roundCoordinate(Double coordinate) {
        return coordinate == null ? null
                : BigDecimal.valueOf(coordinate).setScale(2, RoundingMode.HALF_UP).doubleValue();
    }

    private static String cleanName(String name) {
        if (!StringUtils.hasText(name)) {
            throw new ApiException(HttpStatus.CONFLICT, "Add your name to your profile before using Live Work");
        }
        return name.trim();
    }

    private static String clean(String value) {
        return value == null ? "" : value.trim();
    }

    private static String normalizeCustomCategory(String categoryId, String customCategory) {
        if (!StringUtils.hasText(customCategory)) {
            return null;
        }
        String normalized = customCategory.strip();
        if (!"other".equalsIgnoreCase(categoryId)) {
            throw ApiException.badRequest("A custom category can only be used with Other");
        }
        if (normalized.codePointCount(0, normalized.length()) > 50) {
            throw ApiException.badRequest("Custom category must be 50 characters or fewer");
        }
        if (normalized.codePoints().noneMatch(Character::isLetterOrDigit)) {
            throw ApiException.badRequest("Enter at least one letter or number for the custom category");
        }
        return normalized;
    }

    private static String displayNotificationTitle(String title) {
        return switch (title.trim().toLowerCase()) {
            case "worker accepted your job" -> "Work Accepted";
            case "job cancelled" -> "Work Cancelled";
            case "job completed" -> "Work Completed";
            default -> title.replace("Live Jobs", "Live Work").replace("Live Job", "Live Work");
        };
    }

    private static String displayNotificationBody(String body) {
        return body.replaceAll("(?i)\\baccepted\\s+JOB-[\\w-]+\\.", "accepted your work.")
                .replaceAll("(?i)JOB-[\\w-]+\\s+was cancelled by the client\\.",
                        "Your work was cancelled by the client.")
                .replaceAll("(?i)marked\\s+JOB-[\\w-]+\\s+as completed\\.",
                        "marked the work as completed.")
                .replace("Live Jobs", "Live Work")
                .replace("Live Job", "Live Work");
    }

    private static String firstNonBlank(String preferred, String fallback) {
        return StringUtils.hasText(preferred) ? preferred : fallback;
    }

    private static String initials(String name) {
        String[] parts = name.trim().split("\\s+");
        if (parts.length == 1) {
            return parts[0].substring(0, 1).toUpperCase();
        }
        return (parts[0].substring(0, 1) + parts[1].substring(0, 1)).toUpperCase();
    }
}
