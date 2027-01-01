package com.sahayak.admin.service;

import com.sahayak.admin.client.AuthPartnerClient;
import com.sahayak.admin.client.AuthPartnerClient.PartnerDto;
import com.sahayak.admin.client.CatalogueListingClient;
import com.sahayak.admin.client.InternalCountClients;
import com.sahayak.admin.domain.AdminActivity;
import com.sahayak.admin.repository.AdminActivityRepository;
import com.sahayak.admin.security.AdminJwtService.AdminPrincipal;
import com.sahayak.common.error.ApiException;
import lombok.RequiredArgsConstructor;
import org.springframework.data.domain.PageRequest;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Sort;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDate;
import java.time.ZoneId;
import java.time.Instant;
import java.util.List;
import java.util.Set;
import java.util.UUID;

@Service
@RequiredArgsConstructor
public class PartnerAdminService {

    public static final String ACTION_APPROVED = "PARTNER_APPROVED";
    public static final String ACTION_REJECTED = "PARTNER_REJECTED";
    private static final String TARGET_PARTNER = "PARTNER";
    private static final Set<String> STATUSES = Set.of("PENDING", "APPROVED", "REJECTED");
    private static final int MAX_REASON_LENGTH = 500;
    private static final int MAX_PAGE_SIZE = 100;
    private static final ZoneId BUSINESS_ZONE = ZoneId.of("Asia/Kolkata");

    public record Dashboard(long pendingPartners, long approvedPartners, long rejectedPartners, long actionsToday,
                            long customers, long totalBookings, long activeBookings,
                            long completedBookings, long cancelledBookings) {
    }

    public record ActivityView(UUID id, String adminEmail, String action, String targetType,
                               String targetId, String details, Instant createdAt) {
    }

    public record ActivityPage(List<ActivityView> items, int page, int size, long totalElements, int totalPages) {
    }

    private final AuthPartnerClient partners;
    private final CatalogueListingClient listings;
    private final AdminActivityRepository activity;
    private final InternalCountClients counts;

    public List<PartnerDto> list(String status) {
        String normalized = status == null ? "PENDING" : status.trim().toUpperCase();
        if (!STATUSES.contains(normalized)) {
            throw ApiException.badRequest("status must be PENDING, APPROVED or REJECTED");
        }
        return partners.list(normalized);
    }

    public Dashboard dashboard() {
        Instant startOfDay = LocalDate.now(BUSINESS_ZONE).atStartOfDay(BUSINESS_ZONE).toInstant();
        var users = counts.userSummary();
        var bookings = counts.bookingSummary();
        return new Dashboard(
                partners.list("PENDING").size(),
                partners.list("APPROVED").size(),
                partners.list("REJECTED").size(),
                activity.countByCreatedAtGreaterThanEqual(startOfDay),
                users.customers(),
                bookings.total(),
                bookings.active(),
                bookings.completed(),
                bookings.cancelled());
    }

    @Transactional
    public PartnerDto approve(AdminPrincipal admin, UUID partnerId) {
        // Publish first: a failure here leaves the partner PENDING so the admin can retry.
        partners.list("PENDING").stream()
                .filter(p -> partnerId.equals(p.id()))
                .findFirst()
                .ifPresent(listings::publish);
        PartnerDto partner = partners.approve(partnerId);
        record(admin, ACTION_APPROVED, partnerId, partner.name() + " (" + partner.email() + ")");
        return partner;
    }

    @Transactional
    public PartnerDto reject(AdminPrincipal admin, UUID partnerId, String reason) {
        if (reason == null || reason.isBlank()) {
            throw ApiException.badRequest("A reason is required to reject a partner");
        }
        String trimmed = reason.trim();
        if (trimmed.length() > MAX_REASON_LENGTH) {
            throw ApiException.badRequest("Reason must be at most " + MAX_REASON_LENGTH + " characters");
        }
        PartnerDto partner = partners.reject(partnerId, trimmed);
        record(admin, ACTION_REJECTED, partnerId, trimmed);
        return partner;
    }

    @Transactional
    public PartnerDto updateCredentials(AdminPrincipal admin, UUID partnerId, String mobile, String password) {
        PartnerDto partner = partners.updateCredentials(partnerId, mobile, password);
        List<String> fields = new java.util.ArrayList<>();
        if (mobile != null && !mobile.isBlank()) fields.add("mobile");
        if (password != null && !password.isBlank()) fields.add("password");
        record(admin, "PARTNER_CREDENTIALS_UPDATED", partnerId, "Updated " + String.join(" and ", fields));
        return partner;
    }

    @Transactional
    public PartnerDto create(AdminPrincipal admin, String name, String mobile, String email, String password,
                             String categoryId, String shopName, String address) {
        PartnerDto partner = partners.createFromAdmin(name, mobile, email, password, categoryId, shopName, address);
        record(admin, "PARTNER_CREATED", partner.id(), "Created pending Sahayak account");
        return partner;
    }

    @Transactional
    public PartnerDto updateProfile(AdminPrincipal admin, UUID partnerId, String name, String email,
                                    String shopName, String address) {
        PartnerDto partner = partners.updateProfile(partnerId, name, email, shopName, address);
        record(admin, "PARTNER_PROFILE_UPDATED", partnerId, "Updated profile details");
        return partner;
    }

    @Transactional
    public void erase(AdminPrincipal admin, UUID partnerId) {
        listings.unpublish(partnerId.toString());
        partners.erase(partnerId);
        record(admin, "PARTNER_ERASED", partnerId, "Personal account data erased");
    }

    public ActivityPage activity(int page, int size) {
        int safePage = Math.max(page, 0);
        int safeSize = Math.min(Math.max(size, 1), MAX_PAGE_SIZE);
        Page<AdminActivity> result = activity.findAll(
                PageRequest.of(safePage, safeSize, Sort.by(Sort.Direction.DESC, "createdAt")));
        List<ActivityView> items = result.getContent().stream()
                .map(a -> new ActivityView(a.getId(), a.getAdminEmail(), a.getAction(), a.getTargetType(),
                        a.getTargetId(), a.getDetails(), a.getCreatedAt()))
                .toList();
        return new ActivityPage(items, safePage, safeSize, result.getTotalElements(), result.getTotalPages());
    }

    private void record(AdminPrincipal admin, String action, UUID partnerId, String details) {
        activity.save(new AdminActivity(admin.id(), admin.email(), action, TARGET_PARTNER,
                partnerId.toString(), details));
    }
}
