package com.sahayak.notifications.service;

import com.sahayak.common.error.ApiException;
import com.sahayak.notifications.domain.DeviceTokenRepository;
import com.sahayak.notifications.domain.Notification;
import com.sahayak.notifications.domain.NotificationKind;
import com.sahayak.notifications.domain.NotificationRepository;
import com.sahayak.notifications.web.dto.NotificationDtos.BroadcastDto;
import com.sahayak.notifications.web.dto.NotificationDtos.BroadcastRequest;
import com.sahayak.notifications.web.dto.NotificationDtos.CreateNotificationRequest;
import com.sahayak.notifications.web.dto.NotificationDtos.NotificationDto;
import com.sahayak.notifications.web.dto.NotificationDtos.PageDto;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.data.domain.Sort;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Instant;
import java.util.List;
import java.util.UUID;

@Service
public class NotificationService {

    private final NotificationRepository repository;
    private final DeviceTokenRepository deviceTokens;
    private final PushService pushService;

    public NotificationService(NotificationRepository repository, DeviceTokenRepository deviceTokens,
                               PushService pushService) {
        this.repository = repository;
        this.deviceTokens = deviceTokens;
        this.pushService = pushService;
    }

    /** Removes a user's notifications and push tokens once their account is erased. Safe to repeat. */
    @Transactional
    public void eraseUser(UUID userId) {
        repository.deleteByUserId(userId);
        deviceTokens.deleteByUserId(userId);
    }

    @Transactional(readOnly = true)
    public PageDto<NotificationDto> list(UUID userId, NotificationKind kind, int page, int limit) {
        PageRequest request = PageRequest.of(page - 1, limit, Sort.by(Sort.Direction.DESC, "createdAt"));
        Page<Notification> result = kind == null
                ? repository.findByUserId(userId, request)
                : repository.findByUserIdAndKind(userId, kind, request);
        return new PageDto<>(
                result.map(NotificationService::toDto).getContent(),
                page,
                limit,
                result.getTotalElements(),
                result.hasNext());
    }

    @Transactional
    public NotificationDto markRead(UUID userId, UUID notificationId) {
        Notification notification = repository.findByIdAndUserId(notificationId, userId)
                .orElseThrow(() -> ApiException.notFound("Notification not found"));
        notification.markRead();
        return toDto(notification);
    }

    @Transactional
    public void delete(UUID userId, UUID notificationId) {
        Notification notification = repository.findByIdAndUserId(notificationId, userId)
                .orElseThrow(() -> ApiException.notFound("Notification not found"));
        repository.delete(notification);
    }

    @Transactional
    public int markAllRead(UUID userId) {
        return repository.markAllRead(userId);
    }

    @Transactional
    public int clearAll(UUID userId) {
        return repository.deleteByUserId(userId);
    }

    @Transactional
    public NotificationDto create(CreateNotificationRequest request) {
        Notification notification = new Notification(
                request.userId(),
                request.kind(),
                request.title(),
                request.body(),
                request.bookingId(),
                Instant.now());
        NotificationDto dto = toDto(repository.save(notification));
        pushService.sendToUsers(
                List.of(request.userId()), request.kind(), request.title(), request.body(),
                request.bookingId());
        return dto;
    }

    /** Fan-out: one row per recipient so per-user read state and listing work unchanged. */
    @Transactional
    public BroadcastDto broadcast(BroadcastRequest request) {
        Instant now = Instant.now();
        List<Notification> rows = request.userIds().stream()
                .map(userId -> new Notification(userId, request.kind(), request.title(), request.body(), null, now))
                .toList();
        int created = repository.saveAll(rows).size();
        PushService.DeliverySummary delivery =
                pushService.sendToUsers(
                        request.userIds(), request.kind(), request.title(), request.body());
        return new BroadcastDto(created, delivery.configured(), delivery.devices(),
                delivery.delivered(), delivery.failed());
    }

    private static NotificationDto toDto(Notification n) {
        return new NotificationDto(
                n.getId(),
                n.getKind(),
                n.getTitle(),
                n.getBody(),
                n.getBookingId(),
                n.isRead(),
                n.getCreatedAt());
    }
}
