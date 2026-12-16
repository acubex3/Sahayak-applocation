package com.sahayak.booking.web;

import com.sahayak.booking.security.AuthUser;
import com.sahayak.booking.service.RajuAiService;
import com.sahayak.booking.web.dto.RajuChatDtos.ChatRequest;
import com.sahayak.booking.web.dto.RajuChatDtos.ChatResponse;
import com.sahayak.common.api.ApiResponse;
import jakarta.validation.Valid;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/v1/assistant/raju")
public class RajuChatController {

    private final RajuAiService rajuAi;

    public RajuChatController(RajuAiService rajuAi) {
        this.rajuAi = rajuAi;
    }

    @PostMapping("/chat")
    public ApiResponse<ChatResponse> chat(@AuthenticationPrincipal AuthUser user,
                                          @Valid @RequestBody ChatRequest request) {
        return ApiResponse.ok(rajuAi.chat(user, request));
    }
}
