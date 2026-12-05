package com.sahayak.booking.web;

import com.sahayak.booking.security.AuthUser;
import com.sahayak.booking.service.SupportService;
import com.sahayak.booking.web.dto.SupportDtos.CreateTicketRequest;
import com.sahayak.booking.web.dto.SupportDtos.TicketDto;
import com.sahayak.common.api.ApiResponse;
import jakarta.validation.Valid;
import org.springframework.http.HttpStatus;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;

@RestController
@RequestMapping("/api/v1/support/tickets")
public class SupportController {

    private final SupportService service;

    public SupportController(SupportService service) {
        this.service = service;
    }

    @GetMapping
    public ApiResponse<List<TicketDto>> list(@AuthenticationPrincipal AuthUser user) {
        return ApiResponse.ok(service.list(user));
    }

    @PostMapping
    @ResponseStatus(HttpStatus.CREATED)
    public ApiResponse<TicketDto> create(@AuthenticationPrincipal AuthUser user,
                                         @Valid @RequestBody CreateTicketRequest request) {
        return ApiResponse.ok(service.create(user, request));
    }
}
