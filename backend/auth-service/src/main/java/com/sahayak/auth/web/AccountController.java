package com.sahayak.auth.web;

import com.sahayak.auth.security.SecurityUtils;
import com.sahayak.auth.service.ProfileService;
import com.sahayak.auth.web.dto.AuthDtos.DeletionResponse;
import com.sahayak.common.api.ApiResponse;
import lombok.RequiredArgsConstructor;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/v1/account")
@RequiredArgsConstructor
public class AccountController {

    private final ProfileService profileService;

    @PostMapping("/deletion-request")
    public ApiResponse<DeletionResponse> requestDeletion(Authentication authentication) {
        return ApiResponse.ok(profileService.requestAccountDeletion(SecurityUtils.currentUserId(authentication)),
                "Deletion requested");
    }
}
