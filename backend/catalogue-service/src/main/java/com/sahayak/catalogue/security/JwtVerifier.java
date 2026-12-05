package com.sahayak.catalogue.security;

import com.sahayak.catalogue.config.CatalogueProperties;
import com.sahayak.common.error.ApiException;
import io.jsonwebtoken.Claims;
import io.jsonwebtoken.JwtException;
import io.jsonwebtoken.Jwts;
import io.jsonwebtoken.security.Keys;
import org.springframework.stereotype.Component;

import javax.crypto.SecretKey;
import java.nio.charset.StandardCharsets;
import java.util.UUID;

/**
 * Verifies access tokens issued by the auth-service. Both services share the same JWT_SECRET,
 * so this class only validates signatures and expiry; it never issues tokens.
 */
@Component
public class JwtVerifier {

    private static final String CLAIM_TYPE = "typ";
    private static final String CLAIM_ROLE = "role";
    private static final String CLAIM_APPROVAL = "apv";
    private static final String TYPE_ACCESS = "access";
    private static final int MIN_SECRET_BYTES = 32;

    private final SecretKey key;

    public JwtVerifier(CatalogueProperties properties) {
        byte[] secret = properties.jwt().secret().getBytes(StandardCharsets.UTF_8);
        if (secret.length < MIN_SECRET_BYTES) {
            throw new IllegalStateException("JWT_SECRET must be at least 32 bytes for HS256");
        }
        this.key = Keys.hmacShaKeyFor(secret);
    }

    public UUID parseAccessUserId(String token) {
        try {
            Claims claims = Jwts.parser().verifyWith(key).build().parseSignedClaims(token).getPayload();
            if (!TYPE_ACCESS.equals(claims.get(CLAIM_TYPE, String.class))) {
                throw ApiException.unauthorized("Invalid token");
            }
            if ("SAHAYAK".equals(claims.get(CLAIM_ROLE, String.class))
                    && !"APPROVED".equals(claims.get(CLAIM_APPROVAL, String.class))) {
                throw ApiException.unauthorized("Partner account is not approved");
            }
            return UUID.fromString(claims.getSubject());
        } catch (JwtException | IllegalArgumentException e) {
            throw ApiException.unauthorized("Invalid or expired token");
        }
    }
}
