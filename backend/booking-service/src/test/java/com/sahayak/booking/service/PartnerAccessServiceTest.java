package com.sahayak.booking.service;

import com.sahayak.booking.domain.PartnerAccessGrant;
import com.sahayak.booking.repository.PartnerAccessGrantRepository;
import com.sahayak.common.error.ApiException;
import org.junit.jupiter.api.Test;

import java.time.Clock;
import java.time.Instant;
import java.time.ZoneOffset;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.*;

class PartnerAccessServiceTest {
    @Test
    void grantRequiresFutureExpiryAndCanBeRevoked() {
        Instant now = Instant.parse("2026-01-01T10:00:00Z");
        UUID partner = UUID.randomUUID();
        PartnerAccessGrantRepository repository = mock(PartnerAccessGrantRepository.class);
        when(repository.save(any())).thenAnswer(i -> i.getArgument(0));
        PartnerAccessService service = new PartnerAccessService(repository, Clock.fixed(now, ZoneOffset.UTC));
        assertThatThrownBy(() -> service.grant(partner, now, null, "admin"))
                .isInstanceOf(ApiException.class);
        var dto = service.grant(partner, now.plusSeconds(3600), "", "admin");
        assertThat(dto.reason()).isNull();
        PartnerAccessGrant grant = new PartnerAccessGrant(partner, now.plusSeconds(3600), null, "admin", now);
        when(repository.findForUpdate(dto.id(), partner)).thenReturn(Optional.of(grant));
        assertThat(service.revoke(partner, dto.id(), "admin").revokedAt()).isEqualTo(now);
    }

    @Test
    void acceptanceRequiresAnActiveGrant() {
        Instant now = Instant.parse("2026-01-01T10:00:00Z");
        UUID partner = UUID.randomUUID();
        PartnerAccessGrantRepository repository = mock(PartnerAccessGrantRepository.class);
        PartnerAccessService service = new PartnerAccessService(repository, Clock.fixed(now, ZoneOffset.UTC));
        when(repository.findActiveForUpdate(partner, now)).thenReturn(List.of());
        assertThatThrownBy(() -> service.requireAccess(partner)).isInstanceOf(ApiException.class);
        when(repository.findActiveForUpdate(partner, now)).thenReturn(
                List.of(new PartnerAccessGrant(partner, now.plusSeconds(60), null, "admin", now)));
        service.requireAccess(partner);
    }
}
