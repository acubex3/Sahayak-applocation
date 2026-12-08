package com.sahayak.auth.security;

import com.sahayak.auth.config.SahayakProperties;
import com.sahayak.auth.domain.ApprovalStatus;
import com.sahayak.auth.domain.UserRole;
import com.sahayak.common.error.ApiException;
import org.junit.jupiter.api.Test;

import java.time.Duration;
import java.util.UUID;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

class JwtServiceTest {

    private static final String SECRET = "test-secret-that-is-at-least-thirty-two-bytes-long";

    private final JwtService jwt = new JwtService(properties(SECRET));

    @Test
    void accessTokenRoundTripsUserIdAndRole() {
        UUID userId = UUID.randomUUID();
        JwtService.AccessClaims claims = jwt.parseAccessToken(
                jwt.issueAccessToken(userId, UserRole.SAHAYAK, ApprovalStatus.APPROVED));

        assertThat(claims.userId()).isEqualTo(userId);
        assertThat(claims.role()).isEqualTo(UserRole.SAHAYAK);
    }

    @Test
    void pendingPartnerCanReachOnboardingWithAccessToken() {
        UUID userId = UUID.randomUUID();
        String pending = jwt.issueAccessToken(userId, UserRole.SAHAYAK, ApprovalStatus.PENDING);

        assertThat(jwt.parseAccessToken(pending).userId()).isEqualTo(userId);
    }

    @Test
    void rejectedPartnerAccessTokenIsRejected() {
        String rejected = jwt.issueAccessToken(UUID.randomUUID(), UserRole.SAHAYAK, ApprovalStatus.REJECTED);

        assertThatThrownBy(() -> jwt.parseAccessToken(rejected)).isInstanceOf(ApiException.class);
    }

    @Test
    void refreshTokenCannotBeUsedAsAccessToken() {
        String refresh = jwt.issueRefreshToken(UUID.randomUUID(), UserRole.CUSTOMER);

        assertThatThrownBy(() -> jwt.parseAccessToken(refresh)).isInstanceOf(ApiException.class);
    }

    @Test
    void accessTokenCannotBeUsedAsRefreshToken() {
        String access = jwt.issueAccessToken(UUID.randomUUID(), UserRole.CUSTOMER);

        assertThatThrownBy(() -> jwt.parseRefreshToken(access)).isInstanceOf(ApiException.class);
    }

    @Test
    void expiredAccessTokenIsRejected() {
        JwtService shortLived = new JwtService(properties(SECRET, Duration.ofMillis(-1000)));
        String expired = shortLived.issueAccessToken(UUID.randomUUID(), UserRole.CUSTOMER);

        assertThatThrownBy(() -> shortLived.parseAccessToken(expired)).isInstanceOf(ApiException.class);
    }

    @Test
    void shortSecretIsRejectedAtStartup() {
        assertThatThrownBy(() -> new JwtService(properties("too-short")))
                .isInstanceOf(IllegalStateException.class);
    }

    private static SahayakProperties properties(String secret) {
        return properties(secret, Duration.ofMinutes(15));
    }

    private static SahayakProperties properties(String secret, Duration accessTtl) {
        return new SahayakProperties(
                new SahayakProperties.Jwt(secret, accessTtl, Duration.ofDays(30)),
                new SahayakProperties.Otp(Duration.ofMinutes(5), 5, false),
                new SahayakProperties.Account(Duration.ofDays(30)),
                new SahayakProperties.Storage("./uploads"),
                new SahayakProperties.Google("test-client.apps.googleusercontent.com"),
                new SahayakProperties.Downstream("http://localhost:8083", "http://localhost:8084"));
    }
}
