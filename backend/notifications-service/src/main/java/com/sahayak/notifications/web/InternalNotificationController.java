package com.sahayak.notifications.web;

import com.sahayak.common.api.ApiResponse;
import com.sahayak.common.error.ApiException;
import com.sahayak.notifications.config.NotificationsProperties;
import com.sahayak.notifications.service.NotificationService;
import com.sahayak.notifications.web.dto.NotificationDtos.BroadcastDto;
import com.sahayak.notifications.web.dto.NotificationDtos.BroadcastRequest;
import com.sahayak.notifications.web.dto.NotificationDtos.CreateNotificationRequest;
import com.sahayak.notifications.web.dto.NotificationDtos.NotificationDto;
import jakarta.validation.Valid;
import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestHeader;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;

/**
 * Service-to-service entry point. Other backend services call this with the shared
 * X-Internal-Token header to create a notification for a user. It is not reachable through the app.
 */
@RestController
@RequestMapping("/internal/v1/notifications")
public class InternalNotificationController {

    private static final String HEADER = "X-Internal-Token";

    private final NotificationService service;
    private final byte[] expectedToken;

    public InternalNotificationController(NotificationService service, NotificationsProperties properties) {
        this.service = service;
        String token = properties.internal() == null ? null : properties.internal().token();
        this.expectedToken = token == null ? new byte[0] : token.getBytes(StandardCharsets.UTF_8);
    }

    @PostMapping
    @ResponseStatus(HttpStatus.CREATED)
    public ApiResponse<NotificationDto> create(@RequestHeader(value = HEADER, required = false) String token,
                                               @Valid @RequestBody CreateNotificationRequest request) {
        requireInternalToken(token);
        return ApiResponse.ok(service.create(request));
    }

    @PostMapping("/broadcast")
    @ResponseStatus(HttpStatus.CREATED)
    public ApiResponse<BroadcastDto> broadcast(@RequestHeader(value = HEADER, required = false) String token,
                                               @Valid @RequestBody BroadcastRequest request) {
        requireInternalToken(token);
        return ApiResponse.ok(service.broadcast(request));
    }

    private void requireInternalToken(String provided) {
        if (expectedToken.length == 0 || provided == null
                || !MessageDigest.isEqual(expectedToken, provided.getBytes(StandardCharsets.UTF_8))) {
            throw ApiException.unauthorized("Invalid internal token");
        }
    }
}
