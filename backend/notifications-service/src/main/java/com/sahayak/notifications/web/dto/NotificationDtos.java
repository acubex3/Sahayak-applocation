package com.sahayak.notifications.web.dto;

import com.sahayak.notifications.domain.NotificationKind;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotEmpty;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

import java.time.Instant;
import java.util.List;
import java.util.UUID;

public final class NotificationDtos {

    private NotificationDtos() {
    }

    public record NotificationDto(
            UUID id,
            NotificationKind kind,
            String title,
            String body,
            UUID bookingId,
            boolean read,
            Instant createdAt) {
    }

    public record PageDto<T>(List<T> items, int page, int limit, long total, boolean hasMore) {
    }

    public record ReadAllDto(int updated) {
    }

    public record CreateNotificationRequest(
            @NotNull UUID userId,
            @NotNull NotificationKind kind,
            @NotBlank @Size(max = 160) String title,
            @NotBlank @Size(max = 1000) String body,
            UUID bookingId) {
    }

    public record BroadcastRequest(
            @NotEmpty @Size(max = 500) List<@NotNull UUID> userIds,
            @NotNull NotificationKind kind,
            @NotBlank @Size(max = 160) String title,
            @NotBlank @Size(max = 1000) String body) {
    }

    public record BroadcastDto(int created, boolean pushConfigured, int pushDevices, int pushSent, int pushFailed) {
    }

    public record RegisterDeviceRequest(
            @NotBlank @Size(max = 512) String token,
            @NotBlank @Size(max = 20) String platform) {
    }
}
