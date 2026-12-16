package com.sahayak.notifications.web;

import com.sahayak.common.api.ApiResponse;
import com.sahayak.notifications.security.AuthUser;
import com.sahayak.notifications.domain.NotificationKind;
import com.sahayak.notifications.service.NotificationService;
import com.sahayak.notifications.service.PushService;
import com.sahayak.notifications.web.dto.NotificationDtos.NotificationDto;
import com.sahayak.notifications.web.dto.NotificationDtos.PageDto;
import com.sahayak.notifications.web.dto.NotificationDtos.ReadAllDto;
import com.sahayak.notifications.web.dto.NotificationDtos.RegisterDeviceRequest;
import jakarta.validation.Valid;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import java.util.UUID;

@RestController
@RequestMapping("/api/v1/notifications")
public class NotificationController {

    private static final int MAX_LIMIT = 50;

    private final NotificationService service;
    private final PushService pushService;

    public NotificationController(NotificationService service, PushService pushService) {
        this.service = service;
        this.pushService = pushService;
    }

    @PostMapping("/devices")
    public ApiResponse<Void> registerDevice(@AuthenticationPrincipal AuthUser user,
                                            @Valid @RequestBody RegisterDeviceRequest request) {
        pushService.register(user.id(), request.token(), request.platform());
        return ApiResponse.ok(null);
    }

    @DeleteMapping("/devices/{token}")
    public ApiResponse<Void> unregisterDevice(@AuthenticationPrincipal AuthUser user, @PathVariable String token) {
        pushService.unregister(user.id(), token);
        return ApiResponse.ok(null);
    }

    @GetMapping
    public ApiResponse<PageDto<NotificationDto>> list(@AuthenticationPrincipal AuthUser user,
                                                      @RequestParam(required = false) String kind,
                                                      @RequestParam(defaultValue = "1") int page,
                                                      @RequestParam(defaultValue = "20") int limit) {
        NotificationKind filter = kind == null || kind.isBlank() ? null : NotificationKind.fromWire(kind);
        return ApiResponse.ok(service.list(user.id(), filter, Math.max(1, page),
                Math.min(Math.max(1, limit), MAX_LIMIT)));
    }

    @PutMapping("/{id}/read")
    public ApiResponse<NotificationDto> markRead(@AuthenticationPrincipal AuthUser user, @PathVariable UUID id) {
        return ApiResponse.ok(service.markRead(user.id(), id));
    }

    @DeleteMapping("/{id}")
    public ApiResponse<Void> delete(@AuthenticationPrincipal AuthUser user, @PathVariable UUID id) {
        service.delete(user.id(), id);
        return ApiResponse.ok(null);
    }

    @PostMapping("/read-all")
    public ApiResponse<ReadAllDto> markAllRead(@AuthenticationPrincipal AuthUser user) {
        return ApiResponse.ok(new ReadAllDto(service.markAllRead(user.id())));
    }

    @DeleteMapping
    public ApiResponse<Void> clearAll(@AuthenticationPrincipal AuthUser user) {
        service.clearAll(user.id());
        return ApiResponse.ok(null);
    }
}
