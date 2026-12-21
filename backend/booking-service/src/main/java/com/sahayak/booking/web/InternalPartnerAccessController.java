package com.sahayak.booking.web;

import com.sahayak.booking.service.PartnerAccessService;
import com.sahayak.booking.service.UserAccessService;
import com.sahayak.common.api.ApiResponse;
import com.sahayak.common.error.ApiException;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestHeader;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RestController;

import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.util.UUID;

@RestController
@RequestMapping("/internal/v1/partner-access")
public class InternalPartnerAccessController {

    private static final String HEADER = "X-Internal-Token";
    private final PartnerAccessService access;
    private final UserAccessService userAccess;
    private final String internalToken;

    public InternalPartnerAccessController(
            PartnerAccessService access,
            UserAccessService userAccess,
            @Value("${sahayak.internal.token}") String internalToken) {
        this.access = access;
        this.userAccess = userAccess;
        this.internalToken = internalToken;
    }

    @GetMapping("/{partnerId}/active")
    public ApiResponse<Boolean> hasActiveAccess(
            @RequestHeader(value = HEADER, required = false) String token,
            @PathVariable UUID partnerId) {
        requireInternalToken(token);
        return ApiResponse.ok(access.hasActiveAccess(partnerId));
    }

    @PostMapping("/live-work/{userId}/{product}/consume")
    public ApiResponse<Boolean> consumeLiveWorkAccess(
            @RequestHeader(value = HEADER, required = false) String token,
            @PathVariable UUID userId,
            @PathVariable String product) {
        requireInternalToken(token);
        return ApiResponse.ok(userAccess.consumeLiveWorkAccess(userId, product));
    }

    private void requireInternalToken(String provided) {
        if (internalToken == null || internalToken.isBlank() || provided == null
                || !MessageDigest.isEqual(
                        internalToken.getBytes(StandardCharsets.UTF_8),
                        provided.getBytes(StandardCharsets.UTF_8))) {
            throw ApiException.unauthorized("Invalid internal token");
        }
    }
}
