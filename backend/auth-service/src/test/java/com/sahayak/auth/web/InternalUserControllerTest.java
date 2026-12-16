package com.sahayak.auth.web;

import com.sahayak.auth.domain.User;
import com.sahayak.auth.domain.UserRole;
import com.sahayak.auth.repository.UserRepository;
import com.sahayak.common.error.ApiException;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.time.Instant;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

@ExtendWith(MockitoExtension.class)
class InternalUserControllerTest {

    @Mock
    private UserRepository users;

    @Mock
    private User customer;

    @Test
    void customerDirectoryRequiresInternalTokenAndReturnsVerifiedStatus() {
        UUID id = UUID.randomUUID();
        when(customer.getId()).thenReturn(id);
        when(customer.getName()).thenReturn("Asha Kumar");
        when(customer.getMobile()).thenReturn("9876543210");
        when(customer.getEmail()).thenReturn("asha@example.com");
        when(customer.isMobileVerified()).thenReturn(true);
        when(customer.getAddress()).thenReturn("Pune");
        when(customer.getCreatedAt()).thenReturn(Instant.parse("2026-02-01T10:00:00Z"));
        when(customer.getUpdatedAt()).thenReturn(Instant.parse("2026-02-02T10:00:00Z"));
        when(users.findByRoleAndErasedAtIsNullOrderByCreatedAtDesc(UserRole.CUSTOMER))
                .thenReturn(List.of(customer));

        var result = new InternalUserController(users, "internal-secret").customers("internal-secret");

        assertEquals(1, result.data().size());
        assertEquals(id, result.data().get(0).id());
        assertEquals(true, result.data().get(0).mobileVerified());
        verify(users).findByRoleAndErasedAtIsNullOrderByCreatedAtDesc(UserRole.CUSTOMER);
    }

    @Test
    void customerDirectoryRejectsInvalidInternalToken() {
        var controller = new InternalUserController(users, "internal-secret");

        ApiException error = assertThrows(ApiException.class, () -> controller.customers("invalid"));

        assertEquals(401, error.getStatus().value());
    }

    @Test
    void customerLookupRejectsErasedAccounts() {
        UUID id = UUID.randomUUID();
        when(users.findById(id)).thenReturn(Optional.of(customer));
        when(customer.getRole()).thenReturn(UserRole.CUSTOMER);
        when(customer.isErased()).thenReturn(true);
        var controller = new InternalUserController(users, "internal-secret");

        ApiException error = assertThrows(ApiException.class, () -> controller.customer("internal-secret", id));

        assertEquals(404, error.getStatus().value());
    }

    @Test
    void customerLookupRejectsSahayakAccounts() {
        UUID id = UUID.randomUUID();
        when(users.findById(id)).thenReturn(Optional.of(customer));
        when(customer.getRole()).thenReturn(UserRole.SAHAYAK);
        var controller = new InternalUserController(users, "internal-secret");

        ApiException error = assertThrows(ApiException.class, () -> controller.customer("internal-secret", id));

        assertEquals(404, error.getStatus().value());
    }
}
