package com.sahayak.livejobs.service;

import com.sahayak.common.error.ApiException;
import com.sahayak.livejobs.client.AuthProfileClient;
import com.sahayak.livejobs.domain.JobCategory;
import com.sahayak.livejobs.client.CatalogueClient;
import com.sahayak.livejobs.domain.AssignmentStatus;
import com.sahayak.livejobs.domain.LiveJob;
import com.sahayak.livejobs.domain.LiveJobBlock;
import com.sahayak.livejobs.domain.LiveJobNotification;
import com.sahayak.livejobs.domain.LiveJobAssignment;
import com.sahayak.livejobs.domain.LiveJobStatus;
import com.sahayak.livejobs.repository.JobCategoryRepository;
import com.sahayak.livejobs.repository.LiveJobAssignmentRepository;
import com.sahayak.livejobs.repository.LiveJobBlockRepository;
import com.sahayak.livejobs.repository.LiveJobNotificationRepository;
import com.sahayak.livejobs.repository.LiveJobReportRepository;
import com.sahayak.livejobs.repository.LiveJobRepository;
import com.sahayak.livejobs.security.AuthUser;
import com.sahayak.livejobs.web.dto.LiveJobDtos.BillingDto;
import com.sahayak.livejobs.web.dto.LiveJobDtos.CreateJobRequest;
import com.sahayak.livejobs.web.dto.LiveJobDtos.LiveJobDto;
import com.sahayak.livejobs.web.dto.LiveJobDtos.NotificationDto;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;

import java.time.Clock;
import java.time.Instant;
import java.time.LocalDate;
import java.time.ZoneOffset;
import java.util.Optional;
import java.util.List;
import java.util.UUID;
import org.mockito.ArgumentCaptor;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyInt;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

class LiveJobsServiceTest {

    private final LiveJobRepository jobs = mock(LiveJobRepository.class);
    private final JobCategoryRepository categories = mock(JobCategoryRepository.class);
    private final LiveJobAssignmentRepository assignments = mock(LiveJobAssignmentRepository.class);
    private final LiveJobNotificationRepository notifications = mock(LiveJobNotificationRepository.class);
    private final LiveJobReportRepository reports = mock(LiveJobReportRepository.class);
    private final LiveJobBlockRepository blocks = mock(LiveJobBlockRepository.class);
    private final AuthProfileClient authProfiles = mock(AuthProfileClient.class);
    private final CatalogueClient catalogue = mock(CatalogueClient.class);
    private final LiveJobAccessGuard accessGuard = mock(LiveJobAccessGuard.class);
    private final Clock clock = Clock.fixed(Instant.parse("2025-01-01T00:00:00Z"), ZoneOffset.UTC);

    private LiveJobsService service;

    @BeforeEach
    void setUp() {
        service = new LiveJobsService(
                jobs, categories, assignments, notifications, reports, blocks,
                authProfiles, catalogue, accessGuard, clock);
    }

    @Test
    void billingStaysDisabledAndReturnsNoChargesOrInvoices() {
        UUID workerId = UUID.randomUUID();
        when(assignments.countByWorkerIdAndStatus(workerId, AssignmentStatus.COMPLETED)).thenReturn(3L);

        BillingDto billing = service.billing(new AuthUser(workerId, "SAHAYAK"));

        assertThat(billing.billingConfigured()).isFalse();
        assertThat(billing.jobsCompleted()).isEqualTo(3);
        assertThat(billing.outstandingBalanceInr()).isZero();
        assertThat(billing.totalChargesInr()).isZero();
        assertThat(billing.amountPaidInr()).isZero();
        assertThat(billing.invoices()).isEmpty();
    }

    @Test
    void customOtherCategoryIsTrimmedStoredAndReturnedAsDisplayCategory() {
        UUID clientId = UUID.randomUUID();
        JobCategory other = mockCategory("other", "Other");
        when(categories.findByIdAndActiveTrue("other")).thenReturn(Optional.of(other));
        when(authProfiles.getProfile(clientId)).thenReturn(
                new AuthProfileClient.LiveJobsProfile(
                        clientId, "CUSTOMER", "Customer", "9876543210", true, true, null, null));

        LiveJobDto result = service.create(
                new AuthUser(clientId, "CUSTOMER"), createRequest("other", "  Pet Grooming  "));

        assertThat(result.categoryId()).isEqualTo("other");
        assertThat(result.category()).isEqualTo("Pet Grooming");
        assertThat(result.customCategory()).isEqualTo("Pet Grooming");
        ArgumentCaptor<LiveJob> saved = ArgumentCaptor.forClass(LiveJob.class);
        verify(jobs).save(saved.capture());
        assertThat(saved.getValue().getCategoryId()).isEqualTo("other");
        assertThat(saved.getValue().getCustomCategory()).isEqualTo("Pet Grooming");
    }

    @Test
    void emptyOtherCustomCategoryIsOptionalAndDisplaysOther() {
        UUID clientId = UUID.randomUUID();
        JobCategory other = mockCategory("other", "Other");
        when(categories.findByIdAndActiveTrue("other")).thenReturn(Optional.of(other));
        when(authProfiles.getProfile(clientId)).thenReturn(
                new AuthProfileClient.LiveJobsProfile(
                        clientId, "CUSTOMER", "Customer", "9876543210", true, true, null, null));

        LiveJobDto result = service.create(
                new AuthUser(clientId, "CUSTOMER"), createRequest("other", "   "));

        assertThat(result.category()).isEqualTo("Other");
        assertThat(result.customCategory()).isNull();
    }

    @Test
    void customCategoryMustContainALetterOrNumberAndUseOther() {
        UUID clientId = UUID.randomUUID();
        JobCategory other = mockCategory("other", "Other");
        JobCategory electrician = mockCategory("electrician", "Electrician");
        when(categories.findByIdAndActiveTrue("other")).thenReturn(Optional.of(other));
        when(categories.findByIdAndActiveTrue("electrician")).thenReturn(Optional.of(electrician));

        assertThatThrownBy(() -> service.create(
                new AuthUser(clientId, "CUSTOMER"), createRequest("other", "!!!")))
                .isInstanceOf(ApiException.class)
                .hasMessageContaining("letter or number");

        assertThatThrownBy(() -> service.create(
                new AuthUser(clientId, "CUSTOMER"), createRequest("electrician", "Pet Grooming")))
                .isInstanceOf(ApiException.class)
                .hasMessageContaining("only be used with Other");
    }

    @Test
    void customCategoryLimitCountsUnicodeCharacters() {
        UUID clientId = UUID.randomUUID();
        JobCategory other = mockCategory("other", "Other");
        when(categories.findByIdAndActiveTrue("other")).thenReturn(Optional.of(other));
        when(authProfiles.getProfile(clientId)).thenReturn(
                new AuthProfileClient.LiveJobsProfile(
                        clientId, "CUSTOMER", "Customer", "9876543210", true, true, null, null));
        String fiftyCharacters = "😀".repeat(25) + "a".repeat(25);

        LiveJobDto result = service.create(
                new AuthUser(clientId, "CUSTOMER"), createRequest("other", fiftyCharacters));

        assertThat(result.customCategory()).isEqualTo(fiftyCharacters);
        assertThatThrownBy(() -> service.create(
                new AuthUser(clientId, "CUSTOMER"),
                createRequest("other", fiftyCharacters + "a")))
                .isInstanceOf(ApiException.class)
                .hasMessageContaining("50 characters or fewer");
    }

    @Test
    void deletingALiveJobNotificationIsScopedToTheSignedInUser() {
        UUID userId = UUID.randomUUID();
        LiveJobNotification notification = LiveJobNotification.create(
                userId, UUID.randomUUID(), "Update", "Body", clock.instant());
        when(notifications.findByIdAndUserId(notification.getId(), userId))
                .thenReturn(Optional.of(notification));

        service.deleteNotification(new AuthUser(userId, "SAHAYAK"), notification.getId());

        verify(notifications).delete(notification);
    }

    @Test
    void legacyNotificationWordingIsShownAsLiveWork() {
        UUID userId = UUID.randomUUID();
        LiveJobNotification notification = LiveJobNotification.create(
                userId, UUID.randomUUID(), "Worker accepted your job",
                "A Sahayak accepted JOB-1001.", clock.instant());
        when(notifications.findTop100ByUserIdOrderByCreatedAtDesc(userId))
                .thenReturn(List.of(notification));

        List<NotificationDto> result = service.notifications(new AuthUser(userId, "CUSTOMER"));

        assertThat(result).singleElement().satisfies(item -> {
            assertThat(item.title()).isEqualTo("Work Accepted");
            assertThat(item.body()).isEqualTo("A Sahayak accepted your work.");
        });
    }

    @Test
    void cannotDeleteAnotherUsersLiveJobNotification() {
        UUID userId = UUID.randomUUID();
        UUID notificationId = UUID.randomUUID();
        when(notifications.findByIdAndUserId(notificationId, userId)).thenReturn(Optional.empty());

        assertThatThrownBy(() ->
                service.deleteNotification(new AuthUser(userId, "SAHAYAK"), notificationId))
                .isInstanceOf(ApiException.class);

        verify(notifications, never()).delete(any());
    }

    @Test
    void discoveryHidesExactWorkAddressUntilWorkerAccepts() {
        LiveJob job = availableJob(2);
        job.acceptWorker(clock.instant());
        when(jobs.discover(any(), any(), any(), any(), any(), any(), anyInt(), anyInt()))
                .thenReturn(List.of(job));

        var discovered = service.discover(null, null, 100, null, null).get(0);

        assertThat(discovered.city()).isEqualTo("Test city");
        assertThat(discovered.acceptedCount()).isEqualTo(1);
        assertThat(discovered.status()).isEqualTo(LiveJobStatus.PARTIALLY_FILLED);
        assertThat(discovered.area()).isEmpty();
        assertThat(discovered.pincode()).isEmpty();
        assertThat(discovered.landmarkNote()).isEmpty();
    }

    @Test
    void discoveryHidesJobsOnceAllWorkerSlotsAreFilled() {
        LiveJob job = availableJob(2);
        job.acceptWorker(clock.instant());
        job.acceptWorker(clock.instant());
        when(jobs.discover(any(), any(), any(), any(), any(), any(), anyInt(), anyInt()))
                .thenReturn(List.of(job));

        assertThat(service.discover(null, null, 100, null, null)).isEmpty();
    }

    @Test
    void discoveryHidesJobsWhenEitherUserHasBlockedTheOther() {
        UUID viewerId = UUID.randomUUID();
        LiveJob job = availableJob(2);
        AuthUser viewer = new AuthUser(viewerId, "SAHAYAK");
        when(jobs.discover(any(), any(), any(), any(), any(), any(), anyInt(), anyInt()))
                .thenReturn(List.of(job));
        when(blocks.findByBlockerId(viewerId)).thenReturn(List.of(
                new LiveJobBlock(viewerId, job.getClientId(), "Client", clock.instant())));

        assertThat(service.discover(viewer, null, null, 100, null, null)).isEmpty();

        when(blocks.findByBlockerId(viewerId)).thenReturn(List.of());
        when(blocks.findByBlockedUserId(viewerId)).thenReturn(List.of(
                new LiveJobBlock(job.getClientId(), viewerId, "Sahayak", clock.instant())));
        assertThat(service.discover(viewer, null, null, 100, null, null)).isEmpty();
    }

    @Test
    void acceptedWorkerReceivesPosterPhoneAndFullWorkAddress() {
        UUID workerId = UUID.randomUUID();
        LiveJob job = LiveJob.create(
                "JOB-CONTACT",
                "Test job",
                "general",
                "General",
                "Test description",
                "Any experience",
                UUID.randomUUID(),
                "Test client",
                "9876543210",
                true,
                "Test area",
                "Test city",
                "577201",
                "Near the market",
                null,
                null,
                500,
                1,
                1,
                LocalDate.now(clock).plusDays(1),
                "Day shift",
                clock.instant(),
                clock.instant());
        LiveJobAssignment assignment = LiveJobAssignment.accept(
                job.getId(), workerId, "Worker", true, null, clock.instant());
        when(assignments.findByWorkerIdOrderByAcceptedAtDesc(workerId)).thenReturn(List.of(assignment));
        when(jobs.findAllById(List.of(job.getId()))).thenReturn(List.of(job));

        var work = service.myWork(new AuthUser(workerId, "SAHAYAK")).get(0);

        assertThat(work.clientMobile()).isEqualTo("9876543210");
        assertThat(work.locationAddress()).isEqualTo("Test area, Test city, 577201, Near the market");
    }

    @Test
    void acceptingTheSameJobTwiceIsRejectedBeforeLoadingTheWorkerProfile() {
        UUID workerId = UUID.randomUUID();
        LiveJob job = availableJob(2);
        when(jobs.findForUpdate(job.getId())).thenReturn(Optional.of(job));
        when(assignments.existsByJobIdAndWorkerId(job.getId(), workerId)).thenReturn(true);

        assertThatThrownBy(() -> service.accept(new AuthUser(workerId, "SAHAYAK"), job.getId()))
                .isInstanceOf(ApiException.class);

        verify(authProfiles, never()).getProfile(workerId);
        verify(assignments, never()).save(any());
    }

    @Test
    void customerCanAcceptAnotherUsersJob() {
        UUID workerId = UUID.randomUUID();
        LiveJob job = availableJob(2);
        when(jobs.findForUpdate(job.getId())).thenReturn(Optional.of(job));
        when(assignments.existsByJobIdAndWorkerId(job.getId(), workerId)).thenReturn(false);
        when(authProfiles.getProfile(workerId)).thenReturn(
                new AuthProfileClient.LiveJobsProfile(
                        workerId, "CUSTOMER", "Customer worker", "9876543210",
                        true, true, null, null));
        when(assignments.save(any())).thenAnswer(invocation -> invocation.getArgument(0));
        when(notifications.save(any())).thenAnswer(invocation -> invocation.getArgument(0));

        var work = service.accept(new AuthUser(workerId, "CUSTOMER"), job.getId());

        assertThat(work.clientName()).isEqualTo("Test client");
        verify(assignments).save(any());
        verify(notifications).save(any());
    }

    @Test
    void acceptingAJobAtCapacityIsRejectedWithoutCreatingAnAssignment() {
        UUID workerId = UUID.randomUUID();
        LiveJob job = availableJob(1);
        job.acceptWorker(clock.instant());
        when(jobs.findForUpdate(job.getId())).thenReturn(Optional.of(job));

        assertThatThrownBy(() -> service.accept(new AuthUser(workerId, "SAHAYAK"), job.getId()))
                .isInstanceOf(ApiException.class);

        verify(authProfiles, never()).getProfile(workerId);
        verify(assignments, never()).save(any());
    }

    private LiveJob availableJob(int vacancies) {
        return LiveJob.create(
                "JOB-TEST",
                "Test job",
                "general",
                "General",
                "Test description",
                "Any experience",
                UUID.randomUUID(),
                "Test client",
                false,
                "Test area",
                "Test city",
                "577201",
                "",
                null,
                null,
                500,
                1,
                vacancies,
                LocalDate.now(clock).plusDays(1),
                "Day shift",
                clock.instant());
    }

    private JobCategory mockCategory(String id, String name) {
        JobCategory category = mock(JobCategory.class);
        when(category.getId()).thenReturn(id);
        when(category.getName()).thenReturn(name);
        return category;
    }

    private CreateJobRequest createRequest(String categoryId, String customCategory) {
        return new CreateJobRequest(
                "Temporary help",
                categoryId,
                "Help with home tasks",
                "No prior experience required",
                500,
                1,
                1,
                LocalDate.now(clock).plusDays(1),
                "9 AM to 5 PM",
                "Koramangala",
                "Bengaluru",
                null,
                null,
                null,
                null,
                null,
                customCategory);
    }
}
