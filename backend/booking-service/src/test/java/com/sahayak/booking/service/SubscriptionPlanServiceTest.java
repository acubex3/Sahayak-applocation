package com.sahayak.booking.service;

import com.sahayak.booking.domain.SubscriptionPlanPrice;
import com.sahayak.booking.repository.SubscriptionPlanPriceRepository;
import com.sahayak.common.error.ApiException;
import org.junit.jupiter.api.Test;

import java.time.Clock;
import java.time.Instant;
import java.time.ZoneOffset;
import java.util.Optional;

import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.Mockito.*;

class SubscriptionPlanServiceTest {
    @Test
    void onlySupportedPlansAndValidPricesCanBeConfigured() {
        var repository = mock(SubscriptionPlanPriceRepository.class);
        var plan = mock(SubscriptionPlanPrice.class);
        when(repository.findById("SINGLE")).thenReturn(Optional.of(plan));
        var now = Instant.parse("2026-01-01T10:00:00Z");
        var service = new SubscriptionPlanService(repository, Clock.fixed(now, ZoneOffset.UTC));
        assertThatThrownBy(() -> service.configure("OTHER", 100, true)).isInstanceOf(ApiException.class);
        assertThatThrownBy(() -> service.configure("SINGLE", 0, true)).isInstanceOf(ApiException.class);
        service.configure("SINGLE", 300, true);
        verify(plan).configure(300, true, now);
    }
}
