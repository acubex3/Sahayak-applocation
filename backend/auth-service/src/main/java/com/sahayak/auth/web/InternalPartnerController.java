package com.sahayak.auth.web;

import com.sahayak.auth.domain.ApprovalStatus;
import com.sahayak.auth.service.PartnerApprovalService;
import com.sahayak.auth.service.ProfileService;
import org.springframework.core.io.Resource;
import org.springframework.http.MediaTypeFactory;
import org.springframework.http.ResponseEntity;
import com.sahayak.auth.web.dto.PartnerAdminDtos.PartnerView;
import com.sahayak.auth.web.dto.PartnerAdminDtos.RejectRequest;
import com.sahayak.common.api.ApiResponse;
import com.sahayak.common.error.ApiException;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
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

    private final PartnerApprovalService approvals;
    private final ProfileService profiles;
    private final String internalToken;

    public InternalPartnerController(PartnerApprovalService approvals, ProfileService profiles,
                                     @Value("${sahayak.internal.token}") String internalToken) {
        this.approvals = approvals;
        this.profiles = profiles;
        this.internalToken = internalToken;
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
