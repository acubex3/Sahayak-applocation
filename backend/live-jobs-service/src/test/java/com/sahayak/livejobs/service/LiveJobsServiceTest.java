package com.sahayak.livejobs.service;

import com.sahayak.common.error.ApiException;
import com.sahayak.livejobs.client.AuthProfileClient;
import com.sahayak.livejobs.client.CatalogueClient;
import com.sahayak.livejobs.domain.AssignmentStatus;
import com.sahayak.livejobs.domain.LiveJob;
import com.sahayak.livejobs.domain.LiveJobNotification;
import com.sahayak.livejobs.repository.JobCategoryRepository;
import com.sahayak.livejobs.repository.LiveJobAssignmentRepository;
import com.sahayak.livejobs.repository.LiveJobNotificationRepository;
import com.sahayak.livejobs.repository.LiveJobReportRepository;
import com.sahayak.livejobs.repository.LiveJobRepository;
import com.sahayak.livejobs.security.AuthUser;
import com.sahayak.livejobs.web.dto.LiveJobDtos.BillingDto;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;

import java.time.Clock;
import java.time.Instant;
import java.time.LocalDate;
import java.time.ZoneOffset;
import java.util.Optional;
import java.util.UUID;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.ArgumentMatchers.any;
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
    private final AuthProfileClient authProfiles = mock(AuthProfileClient.class);
    private final CatalogueClient catalogue = mock(CatalogueClient.class);
    private final LiveJobAccessGuard accessGuard = mock(LiveJobAccessGuard.class);
    private final Clock clock = Clock.fixed(Instant.parse("2025-01-01T00:00:00Z"), ZoneOffset.UTC);

    private LiveJobsService service;

    @BeforeEach
    void setUp() {
        service = new LiveJobsService(
                jobs, categories, assignments, notifications, reports, authProfiles, catalogue, accessGuard, clock);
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
}
