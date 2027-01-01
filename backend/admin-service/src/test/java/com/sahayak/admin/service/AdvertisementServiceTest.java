package com.sahayak.admin.service;

import com.fasterxml.jackson.databind.ObjectMapper;
import com.sahayak.admin.domain.Advertisement;
import com.sahayak.admin.domain.AdvertisementRepository;
import com.sahayak.admin.repository.AdminActivityRepository;
import com.sahayak.admin.security.AdminJwtService.AdminPrincipal;
import com.sahayak.admin.web.dto.AdvertisementDtos.AdvertisementRequest;
import com.sahayak.common.error.ApiException;
import org.junit.jupiter.api.Test;

import java.time.Instant;
import java.util.List;
import java.util.UUID;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.Mockito.*;

class AdvertisementServiceTest {
    private final AdvertisementRepository advertisements = mock(AdvertisementRepository.class);
    private final AdminActivityRepository activity = mock(AdminActivityRepository.class);
    private final AdvertisementService service =
            new AdvertisementService(advertisements, activity, new ObjectMapper());
    private final AdminPrincipal admin = new AdminPrincipal(UUID.randomUUID(), "admin@sahayak.example");

    @Test
    void publicAdsRequireEnabledScheduleAndMatchingPosition() {
        Instant now = Instant.parse("2026-01-01T10:00:00Z");
        Advertisement active = ad("CUSTOMER_HOME", true, now.minusSeconds(1), now.plusSeconds(60));
        Advertisement disabled = ad("CUSTOMER_HOME", false, now.minusSeconds(60), null);
        Advertisement expired = ad("CUSTOMER_HOME", true, null, now);
        Advertisement otherPosition = ad("EARNINGS", true, null, null);
        when(advertisements.findAllByOrderByPriorityDescDisplayOrderAscCreatedAtAsc())
                .thenReturn(List.of(active, disabled, expired, otherPosition));

        var result = service.activeAt("CUSTOMER_HOME", now);

        assertThat(result).hasSize(1);
        assertThat(result.get(0).id()).isEqualTo(active.getId());
    }

    @Test
    void rejectsNonHttpsExternalTargets() {
        assertThatThrownBy(() -> service.create(
                request("EXTERNAL_URL", "http://unsafe.example/path", List.of("CUSTOMER_HOME")), admin))
                .isInstanceOf(ApiException.class)
                .hasMessageContaining("HTTPS");
        verifyNoInteractions(advertisements);
    }

    @Test
    void requiresSafeInAppTargetForOffers() {
        assertThatThrownBy(() -> service.create(
                request("OFFER", "//outside.example", List.of("CUSTOMER_HOME")), admin))
                .isInstanceOf(ApiException.class)
                .hasMessageContaining("safe app routes");
        verifyNoInteractions(advertisements);
    }

    @Test
    void recordsImpressionOnlyForActiveAdvertisement() {
        UUID id = UUID.randomUUID();
        Instant now = Instant.parse("2026-01-01T10:00:00Z");
        when(advertisements.recordImpression(id, now)).thenReturn(1);

        service.trackImpression(id, now);

        verify(advertisements).recordImpression(id, now);
    }

    @Test
    void rejectsImpressionForInactiveAdvertisement() {
        UUID id = UUID.randomUUID();
        Instant now = Instant.parse("2026-01-01T10:00:00Z");
        when(advertisements.recordImpression(id, now)).thenReturn(0);

        assertThatThrownBy(() -> service.trackImpression(id, now))
                .isInstanceOf(ApiException.class)
                .hasMessageContaining("Active advertisement");
    }

    private Advertisement ad(String position, boolean enabled, Instant startsAt, Instant endsAt) {
        Advertisement ad = new Advertisement(UUID.randomUUID(), admin.id(), Instant.parse("2026-01-01T09:00:00Z"));
        ad.update(new Advertisement.AdvertisementData("Ad", null, null, null, "NONE", null,
                "[\"" + position + "\"]", 0, 0, enabled, startsAt, endsAt,
                720, 360, "#FFFFFF", "cover"),
                admin.id(), Instant.parse("2026-01-01T09:00:00Z"));
        return ad;
    }

    private static AdvertisementRequest request(String targetType, String targetUrl, List<String> positions) {
        return new AdvertisementRequest("Ad", null, null, null, targetType, targetUrl,
                positions, 0, 0, true, null, null,
                720, 360, "#FFFFFF", "cover");
    }
}
