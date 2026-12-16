package com.sahayak.booking.web.dto;

import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;

import java.util.List;

public final class RajuChatDtos {
    private RajuChatDtos() {
    }

    public record ChatRequest(
            @NotBlank @Size(max = 4000) String message,
            @Size(max = 7_000_000) String imageBase64,
            @Pattern(regexp = "image/(jpeg|png)") String imageMimeType,
            @Size(max = 8) List<@Valid ConversationTurn> history) {
        public ChatRequest(String message, String imageBase64, String imageMimeType) {
            this(message, imageBase64, imageMimeType, null);
        }
    }

    public record ConversationTurn(
            @NotBlank @Pattern(regexp = "user|assistant") String role,
            @NotBlank @Size(max = 1000) String content) {
    }

    public record ChatResponse(String answer) {
    }
}
