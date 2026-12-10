package com.sahayak.auth.service;

import com.sahayak.auth.config.SahayakProperties;
import com.sahayak.auth.domain.User;
import com.sahayak.auth.domain.UserRole;
import com.sahayak.auth.repository.UserRepository;
import com.sahayak.auth.security.FirebasePhoneVerifier;
import com.sahayak.auth.security.GoogleTokenVerifier;
import com.sahayak.auth.security.JwtService;
import com.sahayak.common.error.ApiException;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.security.crypto.bcrypt.BCryptPasswordEncoder;
import org.springframework.security.crypto.password.PasswordEncoder;

import java.time.Duration;
import java.util.Optional;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.when;

class PasswordResetTest {

    private final UserRepository users = mock(UserRepository.class);
    private final OtpService otpService = mock(OtpService.class);
    private final FirebasePhoneVerifier phoneVerifier = mock(FirebasePhoneVerifier.class);
    private final PasswordEncoder encoder = new BCryptPasswordEncoder(4);
    private AuthService service;
    private User user;

    @BeforeEach
    void setUp() {
        var properties = new SahayakProperties(
                new SahayakProperties.Jwt("0123456789012345678901234567890123456789",
                        Duration.ofMinutes(15), Duration.ofDays(30)),
                new SahayakProperties.Otp(Duration.ofMinutes(5), 5, false),
                null, null, null, null);
        service = new AuthService(users, encoder, new JwtService(properties), otpService, properties,
                mock(GoogleTokenVerifier.class), phoneVerifier);
        user = new User(UserRole.CUSTOMER, "Asha", "9876543210", "asha@example.com", encoder.encode("OldPass1!"));
    }

    @Test
    void resetsPasswordForTheVerifiedMobileAndEnforcesSixCharacterMinimum() {
        when(phoneVerifier.verifiedMobile("token")).thenReturn("9876543210");
        when(users.findByMobile("9876543210")).thenReturn(Optional.of(user));

        assertThatThrownBy(() -> service.resetPassword("token", "abc1")).isInstanceOf(ApiException.class);
        service.resetPassword("token", "NewPass1");

        assertThat(encoder.matches("NewPass1", user.getPasswordHash())).isTrue();
    }

    @Test
    void unknownMobileCannotReset() {
        when(phoneVerifier.verifiedMobile("token")).thenReturn("9123456780");
        when(users.findByMobile("9123456780")).thenReturn(Optional.empty());

        assertThatThrownBy(() -> service.resetPassword("token", "NewPass1")).isInstanceOf(ApiException.class);
    }

    @Test
    void invalidPhoneTokenIsRejected() {
        when(phoneVerifier.verifiedMobile("bad")).thenThrow(ApiException.unauthorized("nope"));

        assertThatThrownBy(() -> service.resetPassword("bad", "NewPass1")).isInstanceOf(ApiException.class);
    }
}

