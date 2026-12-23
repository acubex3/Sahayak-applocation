package com.sahayak.admin.service;

import com.fasterxml.jackson.databind.ObjectMapper;
import com.sahayak.admin.client.AuthCustomerClient;
import com.sahayak.admin.client.BookingOpsClient;
import com.sahayak.admin.domain.AdminActivity;
import com.sahayak.admin.repository.AdminActivityRepository;
import com.sahayak.admin.security.AdminJwtService.AdminPrincipal;
import com.sahayak.common.error.ApiException;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.ArgumentCaptor;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.time.Instant;
import java.util.List;
import java.util.UUID;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

@ExtendWith(MockitoExtension.class)
class CustomerAdminServiceTest {

    @Mock
    private AuthCustomerClient customers;

    @Mock
    private BookingOpsClient bookings;

    @Mock
    private AdminActivityRepository activity;

    private final ObjectMapper mapper = new ObjectMapper();

    @Test
    void listCombinesAuthAccountsWithBookingAndTicketSummaries() throws Exception {
        UUID customerId = UUID.randomUUID();
        when(customers.list()).thenReturn(List.of(new AuthCustomerClient.CustomerAccount(
                customerId, "Asha Kumar", "9876543210", "asha@example.com", true, "Pune",
                Instant.parse("2026-02-01T10:00:00Z"), Instant.parse("2026-02-02T10:00:00Z"), "C1")));
        when(bookings.get("/customer-summaries")).thenReturn(mapper.readTree("""
                [{"customerId":"%s","totalBookings":4,"completedBookings":3,
                  "paidAmount":2400,"complaintsCount":2,"feedbackScore":4.5}]
                """.formatted(customerId)));

        var result = new CustomerAdminService(customers, bookings, activity).list();

        assertEquals(1, result.size());
        var customer = result.get(0);
        assertEquals("AK", customer.initials());
        assertEquals("C1", customer.displayId());
        assertEquals(4, customer.totalBookings());
        assertEquals(75, customer.completedRate());
        assertEquals(2400, customer.totalSpend());
        assertEquals(2, customer.complaintsCount());
        assertEquals(4.5, customer.feedbackScore());
        assertEquals("Pune", customer.defaultAddress());
    }

    @Test
    void addNoteValidatesAndPersistsCustomerScopedAuditEntry() {
        UUID customerId = UUID.randomUUID();
        UUID adminId = UUID.randomUUID();
        when(customers.get(customerId)).thenReturn(new AuthCustomerClient.CustomerAccount(
                customerId, "Asha Kumar", "9876543210", "asha@example.com", true, "Pune",
                Instant.now(), Instant.now(), "C1"));
        when(activity.save(any())).thenAnswer(invocation -> invocation.getArgument(0));
        var service = new CustomerAdminService(customers, bookings, activity);

        var note = service.addNote(new AdminPrincipal(adminId, "admin@example.com"),
                customerId, "  Follow up next week  ");

        assertEquals("Follow up next week", note.content());
        assertEquals("admin@example.com", note.author());
        ArgumentCaptor<AdminActivity> saved = ArgumentCaptor.forClass(AdminActivity.class);
        verify(activity).save(saved.capture());
        assertEquals("CUSTOMER_NOTE_ADDED", saved.getValue().getAction());
        assertEquals("CUSTOMER", saved.getValue().getTargetType());
        assertEquals(customerId.toString(), saved.getValue().getTargetId());
        assertEquals("Follow up next week", saved.getValue().getDetails());
    }

    @Test
    void addNoteRejectsBlankContent() {
        var service = new CustomerAdminService(customers, bookings, activity);
        assertThrows(ApiException.class, () -> service.addNote(
                new AdminPrincipal(UUID.randomUUID(), "admin@example.com"), UUID.randomUUID(), "  "));
    }
}
