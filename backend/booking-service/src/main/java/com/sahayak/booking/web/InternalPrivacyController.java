package com.sahayak.booking.web;

import com.sahayak.booking.service.PrivacyDataService;
import com.sahayak.common.error.ApiException;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestHeader;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.util.UUID;

/** Called only by auth-service during account erasure. Guarded by the X-Internal-Token header. */
@RestController
@RequestMapping("/internal/v1/users")
public class InternalPrivacyController {

    private static final String HEADER = "X-Internal-Token";

    private final PrivacyDataService privacyDataService;
    private final String internalToken;

    public InternalPrivacyController(PrivacyDataService privacyDataService,
                                     @Value("${sahayak.internal.token}") String internalToken) {
        this.privacyDataService = privacyDataService;
        this.internalToken = internalToken;
    }

    @PostMapping("/{userId}/erase")
    public ResponseEntity<Void> erase(@RequestHeader(value = HEADER, required = false) String token,
                                      @PathVariable UUID userId) {
        requireInternalToken(token);
        privacyDataService.eraseUser(userId);
        return ResponseEntity.noContent().build();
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
