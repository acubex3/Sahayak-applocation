package com.sahayak.admin.web.dto;

import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;

import java.time.Instant;
import java.util.List;
import java.util.Map;
import java.util.UUID;

public final class HomeBannerDtos {
    private HomeBannerDtos() {
    }

    public record BannerRequest(
            @Size(max = 80) String tagText,
            @NotBlank @Size(max = 120) String headlineLine1,
            @Size(max = 120) String headlineLine2,
            @Size(max = 240) String subtitle,
            @Size(max = 48) String buttonText,
            @Size(max = 1000) String backgroundImageUrl,
            @Size(max = 1000) String foregroundImageUrl,
            @NotNull Map<String, Object> styleConfig,
            @NotNull Map<String, Object> animationConfig,
            @NotBlank @Pattern(regexp = "NONE|CATEGORY|SAHAYAK|LIVE_WORK|EXTERNAL_URL|SCREEN_ROUTE")
            String tapAction,
            @Size(max = 1000) String targetUrl,
            @NotBlank @Pattern(regexp = "ALL_USERS|NEW_USERS|CITY|AREA") String audience,
            @Size(max = 120) String targetCity,
            @Size(max = 120) String targetArea,
            Instant startsAt,
            Instant endsAt,
            @Min(0) @Max(1000) int orderIndex) {
    }

    public record BannerDto(
            UUID id,
            String tagText,
            String headlineLine1,
            String headlineLine2,
            String subtitle,
            String buttonText,
            String backgroundImageUrl,
            String foregroundImageUrl,
            Map<String, Object> styleConfig,
            Map<String, Object> animationConfig,
            String tapAction,
            String targetUrl,
            String audience,
            String targetCity,
            String targetArea,
            Instant startsAt,
            Instant endsAt,
            String status,
            int orderIndex,
            long version,
            Instant createdAt,
            Instant updatedAt) {
    }

    public record ReorderRequest(@NotNull @Size(max = 10) List<@NotNull UUID> bannerIds) {
    }

    public record AssetDto(String imageUrl) {
    }
}
