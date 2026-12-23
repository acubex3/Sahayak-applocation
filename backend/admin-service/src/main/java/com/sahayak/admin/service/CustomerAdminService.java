package com.sahayak.admin.service;

import com.fasterxml.jackson.databind.JsonNode;
import com.sahayak.admin.client.AuthCustomerClient;
import com.sahayak.admin.client.AuthCustomerClient.CustomerAccount;
import com.sahayak.admin.client.BookingOpsClient;
import com.sahayak.admin.domain.AdminActivity;
import com.sahayak.admin.repository.AdminActivityRepository;
import com.sahayak.admin.security.AdminJwtService.AdminPrincipal;
import com.sahayak.common.error.ApiException;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;

import java.time.ZoneId;
import java.time.format.DateTimeFormatter;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.UUID;

@Service
@RequiredArgsConstructor
public class CustomerAdminService {

    private static final String NOTE_ACTION = "CUSTOMER_NOTE_ADDED";
    private static final String CUSTOMER_TARGET = "CUSTOMER";
    private static final DateTimeFormatter DISPLAY_DATE =
            DateTimeFormatter.ofPattern("dd MMM yyyy", Locale.ENGLISH).withZone(ZoneId.of("Asia/Kolkata"));

    public record CustomerNoteView(UUID id, String author, String authorRole,
                                   String createdAt, String content) {
    }
    public record CreateCustomerRequest(String name, String mobile, String email,
                                        String password, String address) {}

    public record CustomerView(
            UUID id,
            String displayId,
            String name,
            String initials,
            String phone,
            String email,
            String registeredAt,
            String registeredIso,
            boolean phoneVerified,
            long totalBookings,
            long completedBookings,
            int completedRate,
            long totalSpend,
            String status,
            String defaultAddress,
            String city,
            List<CustomerNoteView> notes,
            long complaintsCount,
            String lastActiveAt,
            Double feedbackScore) {
    }

    private record BookingSummary(long totalBookings, long completedBookings, long paidAmount,
                                  long complaintsCount, Double feedbackScore) {
        static BookingSummary empty() {
            return new BookingSummary(0, 0, 0, 0, null);
        }
    }

    private final AuthCustomerClient customers;
    private final BookingOpsClient bookings;
    private final AdminActivityRepository activity;

    public List<CustomerView> list() {
        Map<UUID, BookingSummary> summaries = bookingSummaries();
        return customers.list().stream()
                .map(customer -> toView(customer, summaries.getOrDefault(customer.id(), BookingSummary.empty()),
                        List.of()))
                .toList();
    }

    public CustomerView get(UUID id) {
        CustomerAccount customer = customers.get(id);
        List<CustomerNoteView> notes = activity
                .findByActionAndTargetTypeAndTargetIdOrderByCreatedAtDesc(
                        NOTE_ACTION, CUSTOMER_TARGET, id.toString())
                .stream()
                .map(note -> new CustomerNoteView(note.getId(), note.getAdminEmail(), "Admin",
                        note.getCreatedAt().toString(), note.getDetails()))
                .toList();
        return toView(customer, bookingSummaries().getOrDefault(id, BookingSummary.empty()), notes);
    }

    public CustomerView create(AdminPrincipal admin, CreateCustomerRequest request) {
        CustomerAccount created = customers.createCustomer(request.name(), request.mobile(), request.email(),
                request.password(), request.address());
        activity.save(new AdminActivity(admin.id(), admin.email(), "CUSTOMER_CREATED",
                CUSTOMER_TARGET, created.id().toString(), "Created customer account"));
        return toView(created, BookingSummary.empty(), List.of());
    }

    public CustomerView updateProfile(AdminPrincipal admin, UUID customerId, String name,
                                      String email, String address) {
        customers.updateProfile(customerId, name, email, address);
        activity.save(new AdminActivity(admin.id(), admin.email(), "CUSTOMER_PROFILE_UPDATED",
                CUSTOMER_TARGET, customerId.toString(), "Updated profile details"));
        return get(customerId);
    }

    public CustomerNoteView addNote(AdminPrincipal admin, UUID customerId, String content) {
        customers.get(customerId);
        String note = content == null ? "" : content.trim();
        if (note.isEmpty()) {
            throw ApiException.badRequest("Note content is required");
        }
        if (note.length() > 2000) {
            throw ApiException.badRequest("Note must be at most 2000 characters");
        }
        AdminActivity saved = activity.save(new AdminActivity(admin.id(), admin.email(), NOTE_ACTION,
                CUSTOMER_TARGET, customerId.toString(), note));
        return new CustomerNoteView(saved.getId(), saved.getAdminEmail(), "Admin",
                saved.getCreatedAt().toString(), saved.getDetails());
    }

    public CustomerView updateCredentials(AdminPrincipal admin, UUID customerId, String mobile, String password) {
        customers.updateCredentials(customerId, mobile, password);
        activity.save(new AdminActivity(admin.id(), admin.email(), "CUSTOMER_CREDENTIALS_UPDATED",
                CUSTOMER_TARGET, customerId.toString(), changedFields(mobile, password)));
        return get(customerId);
    }

    public void erase(AdminPrincipal admin, UUID customerId) {
        customers.erase(customerId);
        activity.save(new AdminActivity(admin.id(), admin.email(), "CUSTOMER_ERASED",
                CUSTOMER_TARGET, customerId.toString(), "Personal account data erased"));
    }

    private static String changedFields(String mobile, String password) {
        List<String> fields = new ArrayList<>();
        if (mobile != null && !mobile.isBlank()) fields.add("mobile");
        if (password != null && !password.isBlank()) fields.add("password");
        return "Updated " + String.join(" and ", fields);
    }

    private Map<UUID, BookingSummary> bookingSummaries() {
        JsonNode rows = bookings.get("/customer-summaries");
        if (!rows.isArray()) {
            throw new ApiException(HttpStatus.BAD_GATEWAY, "Unexpected customer summary from booking service");
        }
        Map<UUID, BookingSummary> result = new HashMap<>();
        for (JsonNode row : rows) {
            try {
                UUID customerId = UUID.fromString(row.path("customerId").asText());
                result.put(customerId, new BookingSummary(
                        row.path("totalBookings").asLong(),
                        row.path("completedBookings").asLong(),
                        row.path("paidAmount").asLong(),
                        row.path("complaintsCount").asLong(),
                        row.path("feedbackScore").isNumber() ? row.path("feedbackScore").asDouble() : null));
            } catch (IllegalArgumentException error) {
                throw new ApiException(HttpStatus.BAD_GATEWAY, "Invalid customer summary from booking service");
            }
        }
        return result;
    }

    private CustomerView toView(CustomerAccount customer, BookingSummary summary, List<CustomerNoteView> notes) {
        int completedRate = summary.totalBookings() == 0
                ? 0
                : (int) Math.round(summary.completedBookings() * 100.0 / summary.totalBookings());
        String createdAt = customer.createdAt() == null ? "" : customer.createdAt().toString();
        String registeredAt = customer.createdAt() == null ? "Unknown" : DISPLAY_DATE.format(customer.createdAt());
        String address = customer.address() == null ? "" : customer.address();
        String email = customer.email() == null ? "" : customer.email();
        String phone = customer.mobile() == null ? "" : customer.mobile();
        return new CustomerView(customer.id(), customer.displayId(), customer.name(), initials(customer.name()), phone, email,
                registeredAt, createdAt, customer.mobileVerified(), summary.totalBookings(), summary.completedBookings(),
                completedRate, summary.paidAmount(), "Active", address, "",
                new ArrayList<>(notes), summary.complaintsCount(), "Not tracked", summary.feedbackScore());
    }

    private static String initials(String name) {
        if (name == null || name.isBlank()) return "";
        String[] parts = name.trim().split("\\s+");
        StringBuilder initials = new StringBuilder(2);
        for (int index = 0; index < Math.min(parts.length, 2); index++) {
            if (!parts[index].isEmpty()) initials.append(parts[index].charAt(0));
        }
        return initials.toString().toUpperCase(Locale.ROOT);
    }
}
