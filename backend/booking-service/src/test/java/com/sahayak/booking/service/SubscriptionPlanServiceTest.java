package com.sahayak.booking.service;

import com.sahayak.booking.domain.SubscriptionPlanPrice;
import com.sahayak.booking.repository.SubscriptionPlanPriceRepository;
import com.sahayak.common.error.ApiException;
import org.junit.jupiter.api.Test;

import java.time.Clock;
import java.time.Instant;
import java.time.ZoneOffset;
import java.util.List;
import java.util.Optional;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.Mockito.*;

class SubscriptionPlanServiceTest {
    @Test
    void validatesPlanIDsAndPricesWhenConfiguring() {
        var repository = mock(SubscriptionPlanPriceRepository.class);
        var plan = mock(SubscriptionPlanPrice.class);
        when(repository.findById("SINGLE")).thenReturn(Optional.of(plan));
        when(plan.getPlanType()).thenReturn("SINGLE");
        var now = Instant.parse("2026-01-01T10:00:00Z");
        var service = new SubscriptionPlanService(repository, Clock.fixed(now, ZoneOffset.UTC));
        assertThatThrownBy(() -> service.configure("OTHER", 100, true)).isInstanceOf(ApiException.class);
        assertThatThrownBy(() -> service.configure("SINGLE", 0, true)).isInstanceOf(ApiException.class);
        service.configure("SINGLE", 300, true);
        verify(plan).configure(300, true, now);
    }

    @Test
    void publishingRequiresAllThreeSavedPrices() {
        var repository = mock(SubscriptionPlanPriceRepository.class);
        var weekly = mock(SubscriptionPlanPrice.class);
        var monthly = mock(SubscriptionPlanPrice.class);
        var single = mock(SubscriptionPlanPrice.class);
        when(weekly.getPlanType()).thenReturn("WEEKLY");
        when(monthly.getPlanType()).thenReturn("MONTHLY");
        when(single.getPlanType()).thenReturn("SINGLE");
        when(weekly.getPrice()).thenReturn(100);
        when(monthly.getPrice()).thenReturn(300);
        when(single.getPrice()).thenReturn(null);
        when(repository.findAll()).thenReturn(List.of(weekly, monthly, single));
        var now = Instant.parse("2026-01-01T10:00:00Z");
        var service = new SubscriptionPlanService(repository, Clock.fixed(now, ZoneOffset.UTC));

        assertThatThrownBy(service::publish).isInstanceOf(ApiException.class);
        verify(weekly, never()).publish(any());

        when(single.getPrice()).thenReturn(50);
        when(weekly.isEnabled()).thenReturn(true);
        when(monthly.isEnabled()).thenReturn(true);
        when(single.isEnabled()).thenReturn(true);
        when(weekly.getPublishedPrice()).thenReturn(100);
        when(monthly.getPublishedPrice()).thenReturn(300);
        when(single.getPublishedPrice()).thenReturn(50);
        service.publish();
        verify(weekly).publish(now);
        verify(monthly).publish(now);
        verify(single).publish(now);
    }

    @Test
    void unpublishedDraftsAreNotVisibleToPartners() {
        var repository = mock(SubscriptionPlanPriceRepository.class);
        var draft = mock(SubscriptionPlanPrice.class);
        var published = mock(SubscriptionPlanPrice.class);
        when(draft.getPublishedPrice()).thenReturn(null);
        when(published.getPlanType()).thenReturn("WEEKLY");
        when(published.getPublishedPrice()).thenReturn(100);
        when(published.isEnabled()).thenReturn(true);
        when(published.effectivePublishedDisplayName()).thenReturn("Weekly");
        when(published.effectivePublishedDurationDays()).thenReturn(7);
        when(published.effectivePublishedDescription()).thenReturn("");
        when(repository.findAll()).thenReturn(List.of(draft, published));
        var service = new SubscriptionPlanService(repository, Clock.systemUTC());

        assertThat(service.published())
                .containsExactly(new SubscriptionPlanService.PublishedPlanDto("WEEKLY", 100, "Weekly", 7, List.of()));
    }

    @Test
    void publishedPlansExposeTrimmedNonEmptyDescriptionPoints() {
        var repository = mock(SubscriptionPlanPriceRepository.class);
        var published = mock(SubscriptionPlanPrice.class);
        when(published.getPublishedPrice()).thenReturn(100);
        when(published.isEnabled()).thenReturn(true);
        when(published.getPlanType()).thenReturn("WEEKLY");
        when(published.effectivePublishedDisplayName()).thenReturn("Weekly");
        when(published.effectivePublishedDurationDays()).thenReturn(7);
        when(published.effectivePublishedDescription()).thenReturn("  First benefit  \n\nSecond benefit\r\n ");
        when(repository.findAll()).thenReturn(List.of(published));

        var service = new SubscriptionPlanService(repository, Clock.systemUTC());

        assertThat(service.published().get(0).descriptionPoints())
                .containsExactly("First benefit", "Second benefit");
    }

    @Test
    void planDescriptionsAreEditableAndPublishedAsASnapshot() {
        var plan = new SubscriptionPlanPrice("CUSTOM", "Custom", 30, 100, true,
                "First benefit\nSecond benefit", Instant.EPOCH);

        plan.publish(Instant.EPOCH.plusSeconds(1));
        plan.configure("Custom", 30, 100, true, "Draft edit", Instant.EPOCH.plusSeconds(2));

        assertThat(plan.getDescription()).isEqualTo("Draft edit");
        assertThat(plan.getPublishedDescription()).isEqualTo("First benefit\nSecond benefit");
        assertThat(SubscriptionPlanService.PlanDto.from(plan).description()).isEqualTo("Draft edit");
        assertThat(SubscriptionPlanService.PlanDto.from(plan).publishedDescription())
                .isEqualTo("First benefit\nSecond benefit");

        plan.unpublish(Instant.EPOCH.plusSeconds(3));
        assertThat(plan.getPublishedDescription()).isNull();
    }

    @Test
    void singlePlanIsAOneBookingCreditRatherThanAOneDaySubscription() {
        var service = new SubscriptionPlanService(
                mock(SubscriptionPlanPriceRepository.class), Clock.systemUTC());

        assertThat(service.durationDays("SINGLE")).isEqualTo(36_500);
    }
}
