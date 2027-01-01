package com.sahayak.admin.web.dto;

import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotEmpty;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;

import java.time.Instant;
import java.util.List;
import java.util.UUID;

public final class AdvertisementDtos {
    private AdvertisementDtos() {
    }

    public record AdvertisementRequest(
            @NotBlank @Size(max = 120) String title,
            @Size(max = 240) String subtitle,
            @Size(max = 1000) String imageUrl,
            @Size(max = 48) String buttonText,
            @NotBlank @Pattern(regexp = "NONE|EXTERNAL_URL|SUBSCRIPTION|OFFER|LIVE_WORK|BOOKING|PROFILE|CUSTOM_LINK")
            String targetType,
            @Size(max = 1000) String targetUrl,
            @NotEmpty @Size(max = 6)
            List<@NotBlank @Pattern(regexp = "CUSTOMER_HOME|SAHAYAK_HOME|SEARCH_RESULTS|BOOKING_DETAILS|EARNINGS|GLOBAL") String> positions,
            @Min(0) @Max(1000) int priority,
            @Min(0) @Max(10000) int displayOrder,
            boolean enabled,
            Instant startsAt,
            Instant endsAt,
            @Min(100) @Max(2048) Integer imageWidth,
            @Min(100) @Max(2048) Integer imageHeight,
            @Pattern(regexp = "#([A-Fa-f0-9]{6}|[A-Fa-f0-9]{8})") String backgroundColor,
            @Pattern(regexp = "cover|contain|fill|none") String objectFit) {
    }

    public record AdvertisementDto(
            UUID id,
            String title,
            String subtitle,
            String imageUrl,
            String buttonText,
            String targetType,
            String targetUrl,
            List<String> positions,
            int priority,
            int displayOrder,
            boolean enabled,
            Instant startsAt,
            Instant endsAt,
            Integer imageWidth,
            Integer imageHeight,
            String backgroundColor,
            String objectFit,
            long impressions,
            long clicks,
            long version,
            Instant createdAt,
            Instant updatedAt) {
    }

    public record TrackRequest(@NotNull UUID id) {
    }
}
