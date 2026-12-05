package com.sahayak.catalogue.security;

import com.sahayak.catalogue.config.CatalogueProperties;
import com.sahayak.common.error.ApiException;
import io.jsonwebtoken.Jwts;
import io.jsonwebtoken.security.Keys;
import org.junit.jupiter.api.Test;

import javax.crypto.SecretKey;
import java.nio.charset.StandardCharsets;
import java.util.Date;
import java.util.UUID;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

class JwtVerifierTest {

    private static final String SECRET = "test-secret-that-is-at-least-32-bytes-long!!";
    private final JwtVerifier verifier = new JwtVerifier(new CatalogueProperties(new CatalogueProperties.Jwt(SECRET)));

    @Test
    void acceptsAccessTokenFromAuthService() {
        UUID userId = UUID.randomUUID();
        assertThat(verifier.parseAccessUserId(token(SECRET, userId, "access"))).isEqualTo(userId);
    }

    @Test
    void rejectsRefreshToken() {
        String refresh = token(SECRET, UUID.randomUUID(), "refresh");
        assertThatThrownBy(() -> verifier.parseAccessUserId(refresh)).isInstanceOf(ApiException.class);
    }

    @Test
    void rejectsTokenSignedWithDifferentSecret() {
        String forged = token("another-secret-that-is-also-at-least-32-bytes", UUID.randomUUID(), "access");
        assertThatThrownBy(() -> verifier.parseAccessUserId(forged)).isInstanceOf(ApiException.class);
    }

    private static String token(String secret, UUID userId, String type) {
        SecretKey key = Keys.hmacShaKeyFor(secret.getBytes(StandardCharsets.UTF_8));
        return Jwts.builder()
                .subject(userId.toString())
                .claim("typ", type)
                .expiration(new Date(System.currentTimeMillis() + 60_000))
                .signWith(key)
                .compact();
    }
}
