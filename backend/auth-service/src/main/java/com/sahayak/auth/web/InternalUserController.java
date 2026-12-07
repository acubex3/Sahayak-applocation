package com.sahayak.auth.web;

import com.sahayak.auth.domain.UserRole;
import com.sahayak.auth.repository.UserRepository;
import com.sahayak.common.api.ApiResponse;
import com.sahayak.common.error.ApiException;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestHeader;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.util.List;
import java.util.UUID;

/**
 * Called only by admin-service for dashboard counts. Not routed by the gateway; guarded by the X-Internal-Token header.
 */
@RestController
@RequestMapping("/internal/v1/users")
public class InternalUserController {

    private static final String HEADER = "X-Internal-Token";

    public record UserSummary(long customers, long sahayaks) {
    }

    private final UserRepository users;
    private final String internalToken;

    public InternalUserController(UserRepository users,
                                  @Value("${sahayak.internal.token}") String internalToken) {
        this.users = users;
        this.internalToken = internalToken;
    }

    @GetMapping("/summary")
    public ApiResponse<UserSummary> summary(@RequestHeader(value = HEADER, required = false) String token) {
        requireInternalToken(token);
        return ApiResponse.ok(new UserSummary(
                users.countByRole(UserRole.CUSTOMER),
                users.countByRole(UserRole.SAHAYAK)));
    }

    @GetMapping("/ids")
    public ApiResponse<List<UUID>> idsByRole(@RequestHeader(value = HEADER, required = false) String token,
                                             @RequestParam UserRole role) {
        requireInternalToken(token);
        return ApiResponse.ok(users.findIdsByRole(role));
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
