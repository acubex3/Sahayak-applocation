package com.sahayak.auth.web;

import com.sahayak.auth.domain.ApprovalStatus;
import com.sahayak.auth.domain.UserRole;
import com.sahayak.auth.service.AccountErasureService;
import com.sahayak.auth.service.AuthService;
import com.sahayak.auth.service.PartnerApprovalService;
import com.sahayak.auth.service.ProfileService;
import com.sahayak.auth.web.dto.AuthDtos.AdminAccountCredentialsRequest;
import com.sahayak.auth.web.dto.PartnerAdminDtos.PartnerView;
import com.sahayak.auth.web.dto.PartnerAdminDtos.RejectRequest;
import com.sahayak.common.api.ApiResponse;
import com.sahayak.common.error.ApiException;
import jakarta.validation.Valid;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.core.io.Resource;
import org.springframework.http.HttpHeaders;
import org.springframework.http.MediaTypeFactory;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestHeader;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.util.List;
import java.util.UUID;

/**
 * Called only by admin-service. Not routed by the gateway; guarded by the X-Internal-Token header.
 */
@RestController
@RequestMapping("/internal/v1/partners")
public class InternalPartnerController {

    private static final String HEADER = "X-Internal-Token";
    public record AdminPartnerCreateRequest(
            @jakarta.validation.constraints.NotBlank @jakarta.validation.constraints.Size(max = 120) String name,
            @jakarta.validation.constraints.NotBlank String mobile,
            @jakarta.validation.constraints.NotBlank String email,
            @jakarta.validation.constraints.NotBlank @jakarta.validation.constraints.Size(max = 72) String password,
            @jakarta.validation.constraints.NotBlank @jakarta.validation.constraints.Size(max = 64) String categoryId,
            @jakarta.validation.constraints.Size(max = 120) String shopName,
            @jakarta.validation.constraints.Size(max = 255) String address) {}
    public record AdminPartnerProfileRequest(
            @jakarta.validation.constraints.NotBlank @jakarta.validation.constraints.Size(max = 120) String name,
            @jakarta.validation.constraints.NotBlank @jakarta.validation.constraints.Size(max = 255) String email,
            @jakarta.validation.constraints.Size(max = 120) String shopName,
            @jakarta.validation.constraints.Size(max = 255) String address) {}

    private final PartnerApprovalService approvals;
    private final ProfileService profiles;
    private final AuthService auth;
    private final AccountErasureService erasure;
    private final String internalToken;

    public InternalPartnerController(PartnerApprovalService approvals, ProfileService profiles,
                                     AuthService auth, AccountErasureService erasure,
                                     @Value("${sahayak.internal.token}") String internalToken) {
        this.approvals = approvals;
        this.profiles = profiles;
        this.auth = auth;
        this.erasure = erasure;
        this.internalToken = internalToken;
    }

    @PostMapping("/admin-create")
    public ApiResponse<PartnerView> createFromAdmin(
            @RequestHeader(value = HEADER, required = false) String token,
            @Valid @RequestBody AdminPartnerCreateRequest request) {
        requireInternalToken(token);
        return ApiResponse.ok(PartnerView.from(auth.createAccountFromAdmin(UserRole.SAHAYAK, request.name(),
                request.mobile(), request.email(), request.password(), request.categoryId(),
                request.shopName(), request.address())));
    }

    @PutMapping("/{id}/profile")
    public ApiResponse<PartnerView> updateProfile(
            @RequestHeader(value = HEADER, required = false) String token,
            @PathVariable UUID id, @Valid @RequestBody AdminPartnerProfileRequest request) {
        requireInternalToken(token);
        return ApiResponse.ok(PartnerView.from(auth.updateProfileFromAdmin(id, UserRole.SAHAYAK,
                request.name(), request.email(), request.shopName(), request.address())));
    }

    @GetMapping
    public ApiResponse<List<PartnerView>> list(
            @RequestHeader(value = HEADER, required = false) String token,
            @RequestParam(defaultValue = "PENDING") ApprovalStatus status) {
        requireInternalToken(token);
        return ApiResponse.ok(approvals.listByStatus(status).stream().map(PartnerView::from).toList());
    }

    @GetMapping("/{id}/photo")
    public ResponseEntity<Resource> photo(
            @RequestHeader(value = HEADER, required = false) String token,
            @PathVariable UUID id) {
        requireInternalToken(token);
        Resource photo = profiles.adminPartnerPhoto(id);
        return ResponseEntity.ok()
                .contentType(MediaTypeFactory.getMediaType(photo).orElseThrow())
                .body(photo);
    }

    @GetMapping("/{id}/id-proof")
    public ResponseEntity<Resource> idProof(
            @RequestHeader(value = HEADER, required = false) String token,
            @PathVariable UUID id) {
        requireInternalToken(token);
        Resource document = profiles.adminPartnerIdProof(id);
        return ResponseEntity.ok()
                .header(HttpHeaders.CACHE_CONTROL, "private, no-store")
                .header(HttpHeaders.CONTENT_DISPOSITION, "inline")
                .contentType(MediaTypeFactory.getMediaType(document).orElseThrow())
                .body(document);
    }

    @PutMapping("/{id}/credentials")
    public ApiResponse<PartnerView> updateCredentials(
            @RequestHeader(value = HEADER, required = false) String token,
            @PathVariable UUID id,
            @Valid @RequestBody AdminAccountCredentialsRequest request) {
        requireInternalToken(token);
        auth.updateCredentialsFromAdmin(id, UserRole.SAHAYAK, request.mobile(), request.password());
        return ApiResponse.ok(PartnerView.from(approvals.get(id)));
    }

    @DeleteMapping("/{id}")
    public ResponseEntity<Void> erasePartner(
            @RequestHeader(value = HEADER, required = false) String token,
            @PathVariable UUID id) {
        requireInternalToken(token);
        erasure.eraseImmediately(id, UserRole.SAHAYAK);
        return ResponseEntity.noContent().build();
    }

    @PostMapping("/{id}/approve")
    public ApiResponse<PartnerView> approve(
            @RequestHeader(value = HEADER, required = false) String token,
            @PathVariable UUID id) {
        requireInternalToken(token);
        return ApiResponse.ok(PartnerView.from(approvals.approve(id)));
    }

    @PostMapping("/{id}/reject")
    public ApiResponse<PartnerView> reject(
            @RequestHeader(value = HEADER, required = false) String token,
            @PathVariable UUID id,
            @RequestBody RejectRequest request) {
        requireInternalToken(token);
        return ApiResponse.ok(PartnerView.from(approvals.reject(id, request.reason())));
    }

    private void requireInternalToken(String provided) {
        if (internalToken == null || internalToken.isBlank() || provided == null
                || !MessageDigest.isEqual(
                        internalToken.getBytes(StandardCharsets.UTF_8),
                        provided.getBytes(StandardCharsets.UTF_8))) {
            throw ApiException.unauthorized("Invalid internal token");
        }
    }
}
