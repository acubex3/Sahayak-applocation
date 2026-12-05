package com.sahayak.admin.security;

import com.sahayak.common.error.ApiException;
import io.jsonwebtoken.Claims;
import io.jsonwebtoken.JwtException;
import io.jsonwebtoken.Jwts;
import io.jsonwebtoken.security.Keys;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;

import javax.crypto.SecretKey;
import java.nio.charset.StandardCharsets;
import java.time.Duration;
import java.time.Instant;
import java.util.Date;
import java.util.UUID;

@Service
public class AdminJwtService {

    static final String TYPE_ADMIN_ACCESS = "admin-access";
    private static final String CLAIM_TYPE = "typ";
    private static final String CLAIM_EMAIL = "email";
    private static final int MIN_SECRET_BYTES = 32;

    public record AdminPrincipal(UUID id, String email) {
    }

    private final SecretKey key;
    private final Duration ttl;

    public AdminJwtService(@Value("${sahayak.jwt.secret}") String secret,
                           @Value("${sahayak.jwt.access-ttl}") Duration ttl) {
        byte[] bytes = secret.getBytes(StandardCharsets.UTF_8);
        if (bytes.length < MIN_SECRET_BYTES) {
            throw new IllegalStateException("JWT_SECRET must be at least 32 bytes for HS256");
        }
        this.key = Keys.hmacShaKeyFor(bytes);
        this.ttl = ttl;
    }

    public String issue(UUID adminId, String email) {
        Instant now = Instant.now();
        return Jwts.builder()
                .subject(adminId.toString())
                .claim(CLAIM_TYPE, TYPE_ADMIN_ACCESS)
                .claim(CLAIM_EMAIL, email)
                .issuedAt(Date.from(now))
                .expiration(Date.from(now.plus(ttl)))
                .signWith(key)
                .compact();
    }

    public long expiresInSeconds() {
        return ttl.toSeconds();
    }

    public AdminPrincipal parse(String token) {
        try {
            Claims claims = Jwts.parser().verifyWith(key).build().parseSignedClaims(token).getPayload();
            if (!TYPE_ADMIN_ACCESS.equals(claims.get(CLAIM_TYPE, String.class))) {
                throw ApiException.unauthorized("Invalid token");
            }
            return new AdminPrincipal(UUID.fromString(claims.getSubject()), claims.get(CLAIM_EMAIL, String.class));
        } catch (JwtException | IllegalArgumentException e) {
            throw ApiException.unauthorized("Invalid or expired token");
        }
    }
}
