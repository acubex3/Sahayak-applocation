package com.sahayak.booking.web;

import com.sahayak.booking.security.AuthUser;
import com.sahayak.booking.service.AvailabilityService;
import com.sahayak.booking.service.BookingService;
import com.sahayak.booking.service.PartnerAccessService;
import com.sahayak.booking.service.SubscriptionPlanService;
import com.sahayak.booking.service.PartnerAccessService.GrantDto;
import com.sahayak.booking.web.dto.AvailabilityDtos.AvailabilityDto;
import com.sahayak.booking.web.dto.AvailabilityDtos.BlockDto;
import com.sahayak.booking.web.dto.AvailabilityDtos.CreateBlockRequest;
import com.sahayak.booking.web.dto.AvailabilityDtos.ReplaceWorkingHoursRequest;
import com.sahayak.booking.web.dto.BookingDtos.PartnerLinkDto;
import com.sahayak.booking.web.dto.BookingDtos.PartnerLinkRequest;
import com.sahayak.common.api.ApiResponse;
import jakarta.validation.Valid;
import org.springframework.http.HttpStatus;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

import java.util.UUID;
import java.util.List;

@RestController
@RequestMapping("/api/v1/partner")
public class PartnerController {

    private final BookingService service;
    private final AvailabilityService availability;
    private final PartnerAccessService access;
    private final SubscriptionPlanService plans;

    public PartnerController(BookingService service, AvailabilityService availability, PartnerAccessService access,
                             SubscriptionPlanService plans) {
        this.service = service;
        this.availability = availability;
        this.access = access;
        this.plans = plans;
    }

    @GetMapping("/subscription-plans")
    public ApiResponse<List<SubscriptionPlanService.PublishedPlanDto>> plans() {
        return ApiResponse.ok(plans.published());
    }

    @GetMapping("/access")
    public ApiResponse<List<GrantDto>> access(@AuthenticationPrincipal AuthUser user) {
        return ApiResponse.ok(access.list(user.id()));
    }

    @PutMapping("/link")
    public ApiResponse<PartnerLinkDto> link(@AuthenticationPrincipal AuthUser user,
                                            @Valid @RequestBody PartnerLinkRequest request) {
        return ApiResponse.ok(service.linkPartner(user, request.sahayakId()));
    }

    @GetMapping("/availability")
    public ApiResponse<AvailabilityDto> myAvailability(@AuthenticationPrincipal AuthUser user) {
        return ApiResponse.ok(availability.forPartner(user));
    }

    @PutMapping("/availability/hours")
    public ApiResponse<AvailabilityDto> replaceHours(@AuthenticationPrincipal AuthUser user,
                                                     @Valid @RequestBody ReplaceWorkingHoursRequest request) {
        return ApiResponse.ok(availability.replaceWorkingHours(user, request));
    }

    @PostMapping("/availability/blocks")
    @ResponseStatus(HttpStatus.CREATED)
    public ApiResponse<BlockDto> addBlock(@AuthenticationPrincipal AuthUser user,
                                          @Valid @RequestBody CreateBlockRequest request) {
        return ApiResponse.ok(availability.addBlock(user, request));
    }

    @DeleteMapping("/availability/blocks/{id}")
    public ApiResponse<Void> deleteBlock(@AuthenticationPrincipal AuthUser user, @PathVariable UUID id) {
        availability.deleteBlock(user, id);
        return ApiResponse.ok(null);
    }
}
