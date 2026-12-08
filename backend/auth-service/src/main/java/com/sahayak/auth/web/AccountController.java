package com.sahayak.auth.web;

import com.sahayak.auth.security.SecurityUtils;
import com.sahayak.auth.service.ProfileService;
import com.sahayak.auth.web.dto.AuthDtos.AccountExport;
import com.sahayak.auth.web.dto.AuthDtos.ChangePasswordRequest;
import com.sahayak.auth.web.dto.AuthDtos.DeletionResponse;
import com.sahayak.auth.web.dto.AuthDtos.NomineeRequest;
import com.sahayak.auth.web.dto.AuthDtos.PrivacyRequestCreate;
import com.sahayak.auth.web.dto.AuthDtos.PrivacyRequestDto;
import com.sahayak.common.api.ApiResponse;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;

@RestController
@RequestMapping("/api/v1/account")
@RequiredArgsConstructor
public class AccountController {

    private final ProfileService profileService;

    @PostMapping("/change-password")
    public ApiResponse<Void> changePassword(Authentication authentication,
                                            @Valid @RequestBody ChangePasswordRequest request) {
        profileService.changePassword(SecurityUtils.currentUserId(authentication),
                request.currentPassword(), request.newPassword());
        return ApiResponse.ok(null, "Password changed");
    }

    @PostMapping("/deletion-request")
    public ApiResponse<DeletionResponse> requestDeletion(Authentication authentication) {
        return ApiResponse.ok(profileService.requestAccountDeletion(SecurityUtils.currentUserId(authentication)),
                "Deletion requested");
    }

    /** Right of access: the personal data and consent record held by this service. */
    @GetMapping("/export")
    public ApiResponse<AccountExport> export(Authentication authentication) {
        return ApiResponse.ok(profileService.exportAccount(SecurityUtils.currentUserId(authentication)));
    }

    @PutMapping("/nominee")
    public ApiResponse<Void> changeNominee(Authentication authentication,
                                           @Valid @RequestBody NomineeRequest request) {
        profileService.changeNominee(SecurityUtils.currentUserId(authentication), request);
        return ApiResponse.ok(null, "Nominee saved");
    }

    @PostMapping("/privacy-requests")
    public ApiResponse<PrivacyRequestDto> createPrivacyRequest(Authentication authentication,
                                                               @Valid @RequestBody PrivacyRequestCreate request) {
        return ApiResponse.ok(profileService.createPrivacyRequest(SecurityUtils.currentUserId(authentication), request),
                "Request received");
    }

    @GetMapping("/privacy-requests")
    public ApiResponse<List<PrivacyRequestDto>> listPrivacyRequests(Authentication authentication) {
        return ApiResponse.ok(profileService.listPrivacyRequests(SecurityUtils.currentUserId(authentication)));
    }
}
