package com.sahayak.auth.service;

import com.sahayak.auth.domain.User;
import com.sahayak.auth.domain.UserRole;
import com.sahayak.auth.repository.UserRepository;
import com.sahayak.auth.security.FirebasePhoneVerifier;
import com.sahayak.auth.security.GoogleTokenVerifier;
import com.sahayak.auth.security.JwtService;
import com.sahayak.common.error.ApiException;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.security.crypto.password.PasswordEncoder;

import java.util.Optional;
import java.util.UUID;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.when;

@ExtendWith(MockitoExtension.class)
class AuthServiceAdminCredentialsTest {

    @Mock
    private UserRepository users;

    @Mock
    private PasswordEncoder passwords;

    @Test
    void adminCredentialChangeNormalizesPhoneAndHashesPassword() {
        UUID id = UUID.randomUUID();
        User customer = new User(UserRole.CUSTOMER, "Customer", "9876543210", null, "old-hash");
        customer.markMobileVerified();
        when(users.findById(id)).thenReturn(Optional.of(customer));
        when(users.existsByMobileAndIdNot("9123456789", id)).thenReturn(false);
        when(passwords.encode("NewPassword1")).thenReturn("new-hash");

        service().updateCredentialsFromAdmin(id, UserRole.CUSTOMER, "+91 91234 56789", "NewPassword1");

        assertEquals("9123456789", customer.getMobile());
        assertFalse(customer.isMobileVerified());
        assertEquals("new-hash", customer.getPasswordHash());
    }

    @Test
    void adminCredentialChangeRejectsDuplicatePhoneBeforeChangingAnything() {
        UUID id = UUID.randomUUID();
        User customer = new User(UserRole.CUSTOMER, "Customer", "9876543210", null, "old-hash");
        when(users.findById(id)).thenReturn(Optional.of(customer));
        when(users.existsByMobileAndIdNot("9123456789", id)).thenReturn(true);

        assertThrows(ApiException.class, () -> service().updateCredentialsFromAdmin(
                id, UserRole.CUSTOMER, "9123456789", "NewPassword1"));

        assertEquals("9876543210", customer.getMobile());
        assertEquals("old-hash", customer.getPasswordHash());
    }

    @Test
    void adminCredentialChangeRejectsWrongAccountRole() {
        UUID id = UUID.randomUUID();
        User partner = new User(UserRole.SAHAYAK, "Partner", "9876543210", null, "old-hash");
        when(users.findById(id)).thenReturn(Optional.of(partner));

        assertThrows(ApiException.class, () -> service().updateCredentialsFromAdmin(
                id, UserRole.CUSTOMER, "9123456789", null));
    }

    private AuthService service() {
        return new AuthService(users, passwords, mock(JwtService.class), mock(OtpService.class),
                null, mock(GoogleTokenVerifier.class), mock(FirebasePhoneVerifier.class));
    }
}
