package com.sahayak.livejobs.web;

import com.sahayak.common.api.ApiResponse;
import com.sahayak.livejobs.security.AuthUser;
import com.sahayak.livejobs.service.LiveJobsService;
import com.sahayak.livejobs.web.dto.LiveJobDtos.ApplicantDto;
import com.sahayak.livejobs.web.dto.LiveJobDtos.BillingDto;
import com.sahayak.livejobs.web.dto.LiveJobDtos.BlockRequest;
import com.sahayak.livejobs.web.dto.LiveJobDtos.BlockedUserDto;
import com.sahayak.livejobs.web.dto.LiveJobDtos.CategoryDto;
import com.sahayak.livejobs.web.dto.LiveJobDtos.CreateJobRequest;
import com.sahayak.livejobs.web.dto.LiveJobDtos.EarningsDto;
import com.sahayak.livejobs.web.dto.LiveJobDtos.LiveJobDto;
import com.sahayak.livejobs.web.dto.LiveJobDtos.MyPostedJobsDto;
import com.sahayak.livejobs.web.dto.LiveJobDtos.NotificationDto;
import com.sahayak.livejobs.web.dto.LiveJobDtos.ReportReceipt;
import com.sahayak.livejobs.web.dto.LiveJobDtos.ReportRequest;
import com.sahayak.livejobs.web.dto.LiveJobDtos.WorkItemDto;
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
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;
import java.util.UUID;

@RestController
@RequestMapping("/api/v1/live-jobs")
public class LiveJobsController {

    private final LiveJobsService service;

    public LiveJobsController(LiveJobsService service) {
        this.service = service;
    }

    @GetMapping("/categories")
    public ApiResponse<List<CategoryDto>> categories() {
        return ApiResponse.ok(service.categories());
    }

    @GetMapping
    public ApiResponse<List<LiveJobDto>> discover(
            @AuthenticationPrincipal AuthUser user,
            @RequestParam(required = false) String search,
            @RequestParam(required = false) String filter,
            @RequestParam(defaultValue = "100") int radiusKm,
            @RequestParam(required = false) Double lat,
            @RequestParam(required = false) Double lng) {
        return ApiResponse.ok(service.discover(user, search, filter, radiusKm, lat, lng));
    }

    @GetMapping("/blocked-users")
    public ApiResponse<List<BlockedUserDto>> blockedUsers(@AuthenticationPrincipal AuthUser user) {
        return ApiResponse.ok(service.blockedUsers(user));
    }

    @PostMapping("/blocked-users/{blockedUserId}/unblock")
    public ApiResponse<Void> unblockUser(@AuthenticationPrincipal AuthUser user,
                                         @PathVariable UUID blockedUserId) {
        service.unblockUser(user, blockedUserId);
        return ApiResponse.ok(null);
    }

    @GetMapping("/my-posted")
    public ApiResponse<MyPostedJobsDto> myPostedJobs(@AuthenticationPrincipal AuthUser user) {
        return ApiResponse.ok(service.myPostedJobs(user));
    }

    @GetMapping("/my-work")
    public ApiResponse<List<WorkItemDto>> myWork(@AuthenticationPrincipal AuthUser user) {
        return ApiResponse.ok(service.myWork(user));
    }

    @GetMapping("/earnings")
    public ApiResponse<EarningsDto> earnings(@AuthenticationPrincipal AuthUser user) {
        return ApiResponse.ok(service.earnings(user));
    }

    @GetMapping("/worker-billing")
    public ApiResponse<BillingDto> billing(@AuthenticationPrincipal AuthUser user) {
        return ApiResponse.ok(service.billing(user));
    }

    @GetMapping("/notifications")
    public ApiResponse<List<NotificationDto>> notifications(@AuthenticationPrincipal AuthUser user) {
        return ApiResponse.ok(service.notifications(user));
    }

    @PostMapping("/notifications/read-all")
    public ApiResponse<Integer> markNotificationsRead(@AuthenticationPrincipal AuthUser user) {
        return ApiResponse.ok(service.markNotificationsRead(user));
    }

    @PutMapping("/notifications/{id}/read")
    public ApiResponse<Void> markNotificationRead(@AuthenticationPrincipal AuthUser user,
                                                   @PathVariable UUID id) {
        service.markNotificationRead(user, id);
        return ApiResponse.ok(null);
    }

    @DeleteMapping("/notifications/{id}")
    public ApiResponse<Void> deleteNotification(@AuthenticationPrincipal AuthUser user,
                                                 @PathVariable UUID id) {
        service.deleteNotification(user, id);
        return ApiResponse.ok(null);
    }

    @DeleteMapping("/notifications")
    public ApiResponse<Integer> clearNotifications(@AuthenticationPrincipal AuthUser user) {
        return ApiResponse.ok(service.clearNotifications(user));
    }

    @GetMapping("/{id}/applicants")
    public ApiResponse<List<ApplicantDto>> applicants(@AuthenticationPrincipal AuthUser user,
                                                       @PathVariable UUID id) {
        return ApiResponse.ok(service.applicants(user, id));
    }

    @GetMapping("/{id}")
    public ApiResponse<LiveJobDto> get(@AuthenticationPrincipal AuthUser user,
                                       @PathVariable UUID id,
                                       @RequestParam(required = false) Double lat,
                                       @RequestParam(required = false) Double lng) {
        return ApiResponse.ok(service.getJob(user, id, lat, lng));
    }

    @PostMapping
    @ResponseStatus(HttpStatus.CREATED)
    public ApiResponse<LiveJobDto> create(@AuthenticationPrincipal AuthUser user,
                                          @Valid @RequestBody CreateJobRequest request) {
        return ApiResponse.ok(service.create(user, request));
    }

    @PostMapping("/{id}/accept")
    public ApiResponse<WorkItemDto> accept(@AuthenticationPrincipal AuthUser user, @PathVariable UUID id) {
        return ApiResponse.ok(service.accept(user, id));
    }

    @PostMapping("/{id}/cancel")
    public ApiResponse<LiveJobDto> cancel(@AuthenticationPrincipal AuthUser user, @PathVariable UUID id) {
        return ApiResponse.ok(service.cancel(user, id));
    }

    @PostMapping("/assignments/{id}/complete")
    public ApiResponse<WorkItemDto> complete(@AuthenticationPrincipal AuthUser user, @PathVariable UUID id) {
        return ApiResponse.ok(service.complete(user, id));
    }

    @PostMapping("/report")
    @ResponseStatus(HttpStatus.CREATED)
    public ApiResponse<ReportReceipt> report(@AuthenticationPrincipal AuthUser user,
                                              @Valid @RequestBody ReportRequest request) {
        return ApiResponse.ok(service.report(user, request));
    }

    @PostMapping("/{id}/block")
    @ResponseStatus(HttpStatus.CREATED)
    public ApiResponse<BlockedUserDto> blockUser(@AuthenticationPrincipal AuthUser user,
                                                  @PathVariable UUID id,
                                                  @RequestBody BlockRequest request) {
        return ApiResponse.ok(service.blockUser(user, id, request.targetUserId()));
    }
}
