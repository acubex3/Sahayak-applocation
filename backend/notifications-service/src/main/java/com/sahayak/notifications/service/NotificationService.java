package com.sahayak.notifications.service;

import com.sahayak.common.error.ApiException;
import com.sahayak.notifications.domain.Notification;
import com.sahayak.notifications.domain.NotificationKind;
import com.sahayak.notifications.domain.NotificationRepository;
import com.sahayak.notifications.web.dto.NotificationDtos.CreateNotificationRequest;
import com.sahayak.notifications.web.dto.NotificationDtos.NotificationDto;
import com.sahayak.notifications.web.dto.NotificationDtos.PageDto;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.data.domain.Sort;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Instant;
import java.util.UUID;

@Service
public class NotificationService {

    private final NotificationRepository repository;

    public NotificationService(NotificationRepository repository) {
        this.repository = repository;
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
    public int markAllRead(UUID userId) {
        return repository.markAllRead(userId);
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
        return toDto(repository.save(notification));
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
