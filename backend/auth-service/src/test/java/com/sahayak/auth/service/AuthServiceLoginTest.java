package com.sahayak.auth.service;

import com.sahayak.auth.domain.User;
import com.sahayak.auth.domain.UserRole;
import com.sahayak.auth.repository.UserRepository;
import com.sahayak.auth.security.JwtService;
import com.sahayak.auth.web.dto.AuthDtos.LoginRequest;
import com.sahayak.common.error.ApiException;
import org.junit.jupiter.api.Test;
import org.springframework.security.crypto.password.PasswordEncoder;

import java.util.Optional;
import java.util.UUID;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

class AuthServiceLoginTest {

    @Test
    void loginAcceptsAnEmailAndPreservesTheExistingPayloadField() {
        User user = customer("person@example.test", "9876543210");
        UserRepository users = mock(UserRepository.class);
        when(users.findByEmail("person@example.test")).thenReturn(Optional.of(user));
        AuthService service = service(users, user);

        var response = service.login(
                new LoginRequest("person@example.test", "password", UserRole.CUSTOMER));

        assertThat(response.user().id()).isEqualTo(user.getId());
        verify(users).findByEmail("person@example.test");
    }

    @Test
    void loginAcceptsAnIndianMobileNumberWithCountryCode() {
        User user = customer("person@example.test", "9876543210");
        UserRepository users = mock(UserRepository.class);
        when(users.findByMobile("9876543210")).thenReturn(Optional.of(user));
        AuthService service = service(users, user);

        var response = service.login(
                new LoginRequest("+91 98765 43210", "password", UserRole.CUSTOMER));

        assertThat(response.user().id()).isEqualTo(user.getId());
        verify(users).findByMobile("9876543210");
    }

    @Test
    void loginRejectsMalformedIdentifierWithoutLookingUpAnAccount() {
        UserRepository users = mock(UserRepository.class);
        AuthService service = service(users, customer("person@example.test", "9876543210"));

        assertThatThrownBy(() -> service.login(
                new LoginRequest("not-a-phone", "password", UserRole.CUSTOMER)))
                .isInstanceOf(ApiException.class)
                .hasMessageContaining("valid email address or mobile number");

        verify(users, never()).findByEmail(any());
        verify(users, never()).findByMobile(any());
    }

    private static User customer(String email, String mobile) {
        return new User(UserRole.CUSTOMER, "Test Customer", mobile, email, "encoded");
    }

    private static AuthService service(UserRepository users, User user) {
        PasswordEncoder encoder = mock(PasswordEncoder.class);
        when(encoder.matches("password", "encoded")).thenReturn(true);
        JwtService jwt = mock(JwtService.class);
        when(jwt.issueAccessToken(eq(user.getId()), eq(UserRole.CUSTOMER), any()))
                .thenReturn("access");
        when(jwt.issueRefreshToken(user.getId(), UserRole.CUSTOMER)).thenReturn("refresh");
        when(jwt.accessTokenSeconds()).thenReturn(300L);
        return new AuthService(users, encoder, jwt, null, null, null, null);
    }
}
