package com.sahayak.auth.security;

import com.sahayak.auth.domain.ApprovalStatus;
import com.sahayak.auth.domain.UserRole;
import com.sahayak.common.error.ApiException;
import com.sahayak.auth.config.SahayakProperties;
import io.jsonwebtoken.Claims;
import io.jsonwebtoken.JwtException;
import io.jsonwebtoken.Jwts;
import io.jsonwebtoken.security.Keys;
import org.springframework.stereotype.Service;

import javax.crypto.SecretKey;
import java.nio.charset.StandardCharsets;
import java.time.Duration;
import java.time.Instant;
import java.util.Date;
import java.util.UUID;

@Service
public class JwtService {

    private static final String CLAIM_ROLE = "role";
    private static final String CLAIM_TYPE = "typ";
    private static final String CLAIM_APPROVAL = "apv";
    private static final String TYPE_ACCESS = "access";
    private static final String TYPE_REFRESH = "refresh";
    private static final int MIN_SECRET_BYTES = 32;

    public record AccessClaims(UUID userId, UserRole role) {
    }

    private final SecretKey key;
    private final Duration accessTtl;
    private final Duration refreshTtl;

    public JwtService(SahayakProperties properties) {
        byte[] secret = properties.jwt().secret().getBytes(StandardCharsets.UTF_8);
        if (secret.length < MIN_SECRET_BYTES) {
            throw new IllegalStateException("JWT_SECRET must be at least 32 bytes for HS256");
        }
        this.key = Keys.hmacShaKeyFor(secret);
        this.accessTtl = properties.jwt().accessTtl();
        this.refreshTtl = properties.jwt().refreshTtl();
    }

    public String issueAccessToken(UUID userId, UserRole role) {
        return issueAccessToken(userId, role, null);
    }

    /**
     * Partner tokens carry the approval status so downstream services can refuse a partner
     * who has not been approved, even if they hold a registration token.
     */
    public String issueAccessToken(UUID userId, UserRole role, ApprovalStatus approval) {
        return build(userId, role, approval, TYPE_ACCESS, accessTtl);
    }

    public String issueRefreshToken(UUID userId, UserRole role) {
        return build(userId, role, null, TYPE_REFRESH, refreshTtl);
    }

    public long accessTokenSeconds() {
        return accessTtl.toSeconds();
    }

    public AccessClaims parseAccessToken(String token) {
        Claims claims = parse(token, TYPE_ACCESS);
        UserRole role = UserRole.valueOf(claims.get(CLAIM_ROLE, String.class));
        if (role == UserRole.SAHAYAK
                && !ApprovalStatus.APPROVED.name().equals(claims.get(CLAIM_APPROVAL, String.class))) {
            throw ApiException.unauthorized("Partner account is not approved");
        }
        return new AccessClaims(UUID.fromString(claims.getSubject()), role);
    }

    public UUID parseRefreshToken(String token) {
        return UUID.fromString(parse(token, TYPE_REFRESH).getSubject());
    }

    private String build(UUID userId, UserRole role, ApprovalStatus approval, String type, Duration ttl) {
        Instant now = Instant.now();
        var builder = Jwts.builder()
                .subject(userId.toString())
                .claim(CLAIM_ROLE, role.name())
                .claim(CLAIM_TYPE, type);
        if (approval != null) {
            builder.claim(CLAIM_APPROVAL, approval.name());
        }
        return builder
                .issuedAt(Date.from(now))
                .expiration(Date.from(now.plus(ttl)))
                .signWith(key)
                .compact();
    }

    private Claims parse(String token, String expectedType) {
        try {
            Claims claims = Jwts.parser().verifyWith(key).build().parseSignedClaims(token).getPayload();
            if (!expectedType.equals(claims.get(CLAIM_TYPE, String.class))) {
                throw ApiException.unauthorized("Invalid token");
            }
            return claims;
        } catch (JwtException | IllegalArgumentException e) {
            throw ApiException.unauthorized("Invalid or expired token");
        }
    }
}
