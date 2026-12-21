package com.sahayak.admin.service;

import com.fasterxml.jackson.databind.ObjectMapper;
import com.sahayak.admin.domain.HomeBanner;
import com.sahayak.admin.domain.HomeBannerRepository;
import com.sahayak.admin.repository.AdminActivityRepository;
import com.sahayak.admin.security.AdminJwtService.AdminPrincipal;
import com.sahayak.admin.web.dto.HomeBannerDtos.BannerRequest;
import com.sahayak.common.error.ApiException;
import org.junit.jupiter.api.Test;

import java.time.Instant;
import java.util.List;
import java.util.Map;
import java.util.UUID;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.*;

class HomeBannerServiceTest {
    private final HomeBannerRepository banners = mock(HomeBannerRepository.class);
    private final AdminActivityRepository activity = mock(AdminActivityRepository.class);
    private final HomeBannerService service =
            new HomeBannerService(banners, activity, new ObjectMapper());
    private final AdminPrincipal admin = new AdminPrincipal(UUID.randomUUID(), "admin@sahayak.example");

    @Test
    void createsDraftAndRecordsAdminActivity() {
        when(banners.count()).thenReturn(0L);
        when(banners.save(any(HomeBanner.class))).thenAnswer(call -> call.getArgument(0));

        var created = service.create(request("Valid headline", "NONE", null), admin);

        assertThat(created.status()).isEqualTo("DRAFT");
        assertThat(created.headlineLine1()).isEqualTo("Valid headline");
        verify(activity).save(any());
    }

    @Test
    void rejectsNonHttpsExternalTargets() {
        assertThatThrownBy(() -> service.create(
                request("Valid headline", "EXTERNAL_URL", "http://unsafe.example/path"), admin))
                .isInstanceOf(ApiException.class)
                .hasMessageContaining("HTTPS");
        verifyNoInteractions(banners);
    }

    @Test
    void enforcesMaximumBannerCount() {
        when(banners.count()).thenReturn(10L);

        assertThatThrownBy(() -> service.create(request("Valid headline", "NONE", null), admin))
                .isInstanceOf(ApiException.class)
                .hasMessageContaining("maximum of 10");
        verify(banners, never()).save(any());
    }

    @Test
    void publicBannersRequirePublishedStatusAndRespectScheduleAndAudience() {
        Instant now = Instant.parse("2026-01-01T10:00:00Z");
        HomeBanner activeCity = banner("CITY", now.minusSeconds(60), now.plusSeconds(60));
        HomeBanner expired = banner("ALL_USERS", now.minusSeconds(120), now.minusSeconds(60));
        when(banners.findAllByStatusOrderByOrderIndexAscCreatedAtAsc("PUBLISHED"))
                .thenReturn(List.of(activeCity, expired));

        var result = service.listPublic(false, "Bengaluru", null, now);

        assertThat(result).hasSize(1);
        assertThat(result.get(0).audience()).isEqualTo("CITY");
    }

    @Test
    void editingPublishedBannerSavesItAsDraftUntilRepublished() {
        Instant now = Instant.parse("2026-01-01T10:00:00Z");
        HomeBanner published = banner("ALL_USERS", now.minusSeconds(60), now.plusSeconds(60));
        when(banners.findById(published.getId())).thenReturn(java.util.Optional.of(published));

        var updated = service.update(
                published.getId(), request("Updated headline", "NONE", null), admin);

        assertThat(updated.status()).isEqualTo("DRAFT");
    }

    private HomeBanner banner(String audience, Instant startsAt, Instant endsAt) {
        HomeBanner banner = new HomeBanner(UUID.randomUUID(), admin.id(), startsAt.minusSeconds(1));
        banner.update(new HomeBanner.HomeBannerData(
                null, "Headline", null, null, null, null, null, "{}", "{}",
                "NONE", null, audience, "Bengaluru", null, startsAt, endsAt, 0), admin.id(), startsAt);
        banner.publish(admin.id(), startsAt);
        return banner;
    }

    private static BannerRequest request(String title, String action, String target) {
        return new BannerRequest(null, title, null, null, null, null, null,
                Map.of(), Map.of(), action, target, "ALL_USERS", null, null,
                null, null, 0);
    }
}
