package com.sahayak.notifications.security;

import com.sahayak.common.error.ApiException;
import com.sahayak.notifications.config.NotificationsProperties;
import io.jsonwebtoken.Claims;
import io.jsonwebtoken.JwtException;
import io.jsonwebtoken.Jwts;
import io.jsonwebtoken.security.Keys;
import org.springframework.stereotype.Component;

import javax.crypto.SecretKey;
import java.nio.charset.StandardCharsets;
import java.util.Set;
import java.util.UUID;

/**
 * Verifies access tokens issued by the auth-service. Both services share the same JWT_SECRET,
 * so this class only validates signatures, expiry and the role claim; it never issues tokens.
 */
@Component
public class JwtVerifier {

    private static final String CLAIM_TYPE = "typ";
    private static final String CLAIM_APPROVAL = "apv";
    private static final String CLAIM_ROLE = "role";
    private static final String TYPE_ACCESS = "access";
    private static final Set<String> ROLES = Set.of("CUSTOMER", "SAHAYAK");
    private static final int MIN_SECRET_BYTES = 32;

    private final SecretKey key;

    public JwtVerifier(NotificationsProperties properties) {
        byte[] secret = properties.jwt().secret().getBytes(StandardCharsets.UTF_8);
        if (secret.length < MIN_SECRET_BYTES) {
            throw new IllegalStateException("JWT_SECRET must be at least 32 bytes for HS256");
        }
        this.key = Keys.hmacShaKeyFor(secret);
    }

    public AuthUser parseAccessToken(String token) {
        try {
            Claims claims = Jwts.parser().verifyWith(key).build().parseSignedClaims(token).getPayload();
            if (!TYPE_ACCESS.equals(claims.get(CLAIM_TYPE, String.class))) {
                throw ApiException.unauthorized("Invalid token");
            }
            String role = claims.get(CLAIM_ROLE, String.class);
            if (role == null || !ROLES.contains(role)) {
                throw ApiException.unauthorized("Invalid token");
            }
            if ("SAHAYAK".equals(role) && !"APPROVED".equals(claims.get(CLAIM_APPROVAL, String.class))) {
                throw ApiException.unauthorized("Partner account is not approved");
            }
            return new AuthUser(UUID.fromString(claims.getSubject()), role);
        } catch (JwtException | IllegalArgumentException e) {
            throw ApiException.unauthorized("Invalid or expired token");
        }
    }
}
