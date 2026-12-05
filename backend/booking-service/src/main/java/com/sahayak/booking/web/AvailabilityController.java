package com.sahayak.booking.web;

import com.sahayak.booking.service.AvailabilityService;
import com.sahayak.booking.web.dto.AvailabilityDtos.AvailabilityDto;
import com.sahayak.common.api.ApiResponse;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/v1/availability")
public class AvailabilityController {

    private final AvailabilityService availability;

    public AvailabilityController(AvailabilityService availability) {
        this.availability = availability;
    }

    @GetMapping("/{sahayakId}")
    public ApiResponse<AvailabilityDto> forSahayak(@PathVariable String sahayakId) {
        return ApiResponse.ok(availability.forSahayak(sahayakId));
    }
}
