package com.sahayak.auth.web;

import com.sahayak.auth.domain.UserRole;
import com.sahayak.auth.domain.User;
import com.sahayak.auth.repository.UserRepository;
import com.sahayak.auth.service.AccountErasureService;
import com.sahayak.auth.service.AuthService;
import com.sahayak.auth.web.dto.AuthDtos.AdminAccountCredentialsRequest;
import com.sahayak.common.api.ApiResponse;
import com.sahayak.common.error.ApiException;
import jakarta.validation.Valid;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestHeader;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;
import java.time.Instant;
import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.util.List;
import java.util.UUID;

/**
 * Called only by admin-service for dashboard counts. Not routed by the gateway; guarded by the X-Internal-Token header.
 */
@RestController
@RequestMapping("/internal/v1/users")
public class InternalUserController {

    private static final String HEADER = "X-Internal-Token";

    public record UserSummary(long customers, long sahayaks) {
    }

    public record CustomerAccount(UUID id, String displayId, String name, String mobile, String email,
                                  boolean mobileVerified, String address, Instant createdAt, Instant updatedAt) {
        static CustomerAccount from(User user) {
            return new CustomerAccount(user.getId(), user.getDisplayId(), user.getName(), user.getMobile(),
                    user.getEmail(),
                    user.isMobileVerified(), user.getAddress(), user.getCreatedAt(), user.getUpdatedAt());
        }
    }

    public record UserIdentity(UUID id, String displayId, UserRole role) {
        static UserIdentity from(User user) {
            return new UserIdentity(user.getId(), user.getDisplayId(), user.getRole());
        }
    }

    public record LiveJobsProfile(UUID id, String role, String name, String mobile, boolean mobileVerified,
                                  boolean profileComplete, Double latitude, Double longitude) {
        static LiveJobsProfile from(User user) {
            return new LiveJobsProfile(user.getId(), user.getRole().name(), user.getName(), user.getMobile(),
                    user.isMobileVerified(), user.isProfileComplete(), user.getLatitude(), user.getLongitude());
        }
    }

    public record AdminAccount(UUID id, String displayId, String role, String name, String mobile, String email,
                                   boolean mobileVerified, String address, String shopName, String categoryId,
                                   String approvalStatus, boolean profileComplete, Instant createdAt, Instant updatedAt) {
            static AdminAccount from(User user) {
                return new AdminAccount(user.getId(), user.getDisplayId(), user.getRole().name(), user.getName(),
                        user.getMobile(), user.getEmail(), user.isMobileVerified(), user.getAddress(),
                        user.getShopName(), user.getCategoryId(), user.getApprovalStatus().name(),
                        user.isProfileComplete(), user.getCreatedAt(), user.getUpdatedAt());
            }
    }

    public record AdminCreateAccountRequest(@jakarta.validation.constraints.NotNull UserRole role,
                                                @jakarta.validation.constraints.NotBlank @jakarta.validation.constraints.Size(max = 120) String name,
                                                @jakarta.validation.constraints.NotBlank String mobile,
                                                @jakarta.validation.constraints.NotBlank String email,
                                                @jakarta.validation.constraints.NotBlank @jakarta.validation.constraints.Size(max = 72) String password,
                                                @jakarta.validation.constraints.Size(max = 64) String categoryId,
                                                @jakarta.validation.constraints.Size(max = 120) String shopName,
            @jakarta.validation.constraints.Size(max = 255) String address) {}

    public record AdminProfileRequest(@jakarta.validation.constraints.NotNull UserRole role,
                                          @jakarta.validation.constraints.Size(max = 120) String name,
                                          @jakarta.validation.constraints.Size(max = 255) String email,
                                          @jakarta.validation.constraints.Size(max = 120) String shopName,
        @jakarta.validation.constraints.Size(max = 255) String address) {}

    private final UserRepository users;
    private final AuthService auth;
    private final AccountErasureService erasure;
    private final String internalToken;

    public InternalUserController(UserRepository users, AuthService auth, AccountErasureService erasure,
                                  @Value("${sahayak.internal.token}") String internalToken) {
        this.users = users;
        this.auth = auth;
        this.erasure = erasure;
        this.internalToken = internalToken;
    }

    @GetMapping("/summary")
    public ApiResponse<UserSummary> summary(@RequestHeader(value = HEADER, required = false) String token) {
        requireInternalToken(token);
        return ApiResponse.ok(new UserSummary(
                users.countByRole(UserRole.CUSTOMER),
                users.countByRole(UserRole.SAHAYAK)));
    }

    @GetMapping("/ids")
    public ApiResponse<List<UUID>> idsByRole(@RequestHeader(value = HEADER, required = false) String token,
                                             @RequestParam UserRole role) {
        requireInternalToken(token);
        return ApiResponse.ok(users.findActiveIdsByRole(role));
    }

    @org.springframework.web.bind.annotation.PostMapping("/display-ids")
    public ApiResponse<List<UserIdentity>> displayIds(
            @RequestHeader(value = HEADER, required = false) String token,
            @RequestBody List<UUID> ids) {
        requireInternalToken(token);
        if (ids == null || ids.size() > 500) {
            throw ApiException.badRequest("At most 500 user IDs may be looked up at once");
        }
        return ApiResponse.ok(users.findAllById(ids).stream().map(UserIdentity::from).toList());
    }

    @GetMapping("/customers")
    public ApiResponse<List<CustomerAccount>> customers(
            @RequestHeader(value = HEADER, required = false) String token) {
        requireInternalToken(token);
        return ApiResponse.ok(users.findByRoleAndErasedAtIsNullOrderByCreatedAtDesc(UserRole.CUSTOMER)
                .stream().map(CustomerAccount::from).toList());
    }

    @GetMapping("/customers/{id}")
    public ApiResponse<CustomerAccount> customer(
            @RequestHeader(value = HEADER, required = false) String token,
            @PathVariable UUID id) {
        requireInternalToken(token);
        User user = users.findById(id)
                .filter(account -> account.getRole() == UserRole.CUSTOMER && !account.isErased())
                .orElseThrow(() -> ApiException.notFound("Customer not found"));
        return ApiResponse.ok(CustomerAccount.from(user));
    }

    @PutMapping("/customers/{id}/credentials")
    public ResponseEntity<Void> updateCustomerCredentials(
            @RequestHeader(value = HEADER, required = false) String token,
            @PathVariable UUID id,
            @Valid @RequestBody AdminAccountCredentialsRequest request) {
        requireInternalToken(token);
        auth.updateCredentialsFromAdmin(id, UserRole.CUSTOMER, request.mobile(), request.password());
        return ResponseEntity.noContent().build();
    }

    @DeleteMapping("/customers/{id}")
    public ResponseEntity<Void> eraseCustomer(
            @RequestHeader(value = HEADER, required = false) String token,
            @PathVariable UUID id) {
        requireInternalToken(token);
        erasure.eraseImmediately(id, UserRole.CUSTOMER);
        return ResponseEntity.noContent().build();
    }

    @GetMapping("/{id}/live-jobs-profile")
    public ApiResponse<LiveJobsProfile> liveJobsProfile(
            @RequestHeader(value = HEADER, required = false) String token,
            @PathVariable UUID id) {
        requireInternalToken(token);
        User user = users.findById(id)
                .filter(account -> !account.isErased())
                .orElseThrow(() -> ApiException.notFound("Account not found"));
        return ApiResponse.ok(LiveJobsProfile.from(user));
    }

    private void requireInternalToken(String provided) {
        if (internalToken == null || internalToken.isBlank() || provided == null
                || !MessageDigest.isEqual(
                        internalToken.getBytes(StandardCharsets.UTF_8),
                        provided.getBytes(StandardCharsets.UTF_8))) {
            throw ApiException.unauthorized("Invalid internal token");
        }
    }

    @PostMapping("/admin")
    public ApiResponse<AdminAccount> createAccountFromAdmin(
            @RequestHeader(value = HEADER, required = false) String token,
            @jakarta.validation.Valid @RequestBody AdminCreateAccountRequest request) {
        requireInternalToken(token);
        User user = auth.createAccountFromAdmin(request.role(), request.name(), request.mobile(), request.email(),
                request.password(), request.categoryId(), request.shopName(), request.address());
        return ApiResponse.ok(AdminAccount.from(user));
    }

    @PutMapping("/{id}/admin-profile")
    public ApiResponse<AdminAccount> updateProfileFromAdmin(
            @RequestHeader(value = HEADER, required = false) String token,
            @PathVariable UUID id,
            @jakarta.validation.Valid @RequestBody AdminProfileRequest request) {
        requireInternalToken(token);
        User user = auth.updateProfileFromAdmin(id, request.role(), request.name(), request.email(),
                request.shopName(), request.address());
        return ApiResponse.ok(AdminAccount.from(user));
    }
}
