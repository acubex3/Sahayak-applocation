package com.sahayak.livejobs.security;

import com.sahayak.common.error.ApiException;
import io.jsonwebtoken.Claims;
import io.jsonwebtoken.JwtException;
import io.jsonwebtoken.Jwts;
import io.jsonwebtoken.security.Keys;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Component;

import javax.crypto.SecretKey;
import java.nio.charset.StandardCharsets;
import java.util.Set;
import java.util.UUID;

@Component
public class JwtVerifier {

    private static final Set<String> ROLES = Set.of("CUSTOMER", "SAHAYAK");
    private final SecretKey key;

    public JwtVerifier(@Value("${sahayak.jwt.secret}") String secret) {
        byte[] bytes = secret.getBytes(StandardCharsets.UTF_8);
        if (bytes.length < 32) {
            throw new IllegalStateException("JWT_SECRET must be at least 32 bytes for HS256");
        }
        key = Keys.hmacShaKeyFor(bytes);
    }

    public AuthUser parseAccessToken(String token) {
        try {
            Claims claims = Jwts.parser().verifyWith(key).build().parseSignedClaims(token).getPayload();
            String role = claims.get("role", String.class);
            if (!"access".equals(claims.get("typ", String.class)) || !ROLES.contains(role)) {
                throw ApiException.unauthorized("Invalid token");
            }
            if ("SAHAYAK".equals(role) && !"APPROVED".equals(claims.get("apv", String.class))) {
                throw ApiException.unauthorized("Partner account is not approved");
            }
            return new AuthUser(UUID.fromString(claims.getSubject()), role);
        } catch (JwtException | IllegalArgumentException ex) {
            throw ApiException.unauthorized("Invalid or expired token");
        }
    }
}
