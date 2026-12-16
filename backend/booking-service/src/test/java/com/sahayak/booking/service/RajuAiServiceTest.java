package com.sahayak.booking.service;

import com.sahayak.booking.security.AuthUser;
import com.sahayak.booking.web.dto.RajuChatDtos.ChatRequest;
import com.sahayak.booking.web.dto.RajuChatDtos.ConversationTurn;
import com.sahayak.common.error.ApiException;
import org.junit.jupiter.api.Test;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.test.web.client.MockRestServiceServer;
import org.springframework.web.client.RestClient;

import java.util.Base64;
import java.util.List;
import java.util.UUID;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.springframework.test.web.client.ExpectedCount.once;
import static org.springframework.test.web.client.match.MockRestRequestMatchers.header;
import static org.springframework.test.web.client.match.MockRestRequestMatchers.jsonPath;
import static org.springframework.test.web.client.match.MockRestRequestMatchers.method;
import static org.springframework.test.web.client.match.MockRestRequestMatchers.requestTo;
import static org.springframework.test.web.client.response.MockRestResponseCreators.withStatus;
import static org.springframework.test.web.client.response.MockRestResponseCreators.withSuccess;
import static org.springframework.http.HttpMethod.POST;

class RajuAiServiceTest {
    private static final String URL =
            "https://generativelanguage.googleapis.com/v1beta/models/gemini-3.6-flash:generateContent";

    private final RestClient.Builder builder = RestClient.builder()
            .baseUrl("https://generativelanguage.googleapis.com/v1beta");
    private final MockRestServiceServer server = MockRestServiceServer.bindTo(builder).build();
    private final RestClient rest = builder.build();
    private final RajuAiService service = new RajuAiService(rest, "test-api-key", true, "gemini-3.6-flash");
    private final AuthUser user = new AuthUser(UUID.randomUUID(), "CUSTOMER");

    @Test
    void sendsRecentConversationAndExplicitImageToGemini() {
        String image = Base64.getEncoder().encodeToString(new byte[]{(byte) 0x89, 0x50, 0x4e});
        List<ConversationTurn> history = List.of(
                new ConversationTurn("user", "My sink is leaking."),
                new ConversationTurn("assistant", "I can help safely."));
        server.expect(once(), requestTo(URL))
                .andExpect(method(POST))
                .andExpect(header("x-goog-api-key", "test-api-key"))
                .andExpect(jsonPath("$.contents").isArray())
                .andExpect(jsonPath("$.contents.length()").value(3))
                .andExpect(jsonPath("$.contents[0].role").value("user"))
                .andExpect(jsonPath("$.contents[0].parts[0].text").value("My sink is leaking."))
                .andExpect(jsonPath("$.contents[1].role").value("model"))
                .andExpect(jsonPath("$.contents[1].parts[0].text").value("I can help safely."))
                .andExpect(jsonPath("$.contents[2].parts.length()").value(2))
                .andExpect(jsonPath("$.contents[2].parts[0].text").value("What is in this photo?"))
                .andExpect(jsonPath("$.contents[2].parts[1].inlineData.mimeType").value("image/png"))
                .andExpect(jsonPath("$.contents[2].parts[1].inlineData.data").value(image))
                .andRespond(withSuccess("""
                        {"candidates":[{"content":{"parts":[{"text":"Try this next."}]}}]}
                        """, MediaType.APPLICATION_JSON));

        var result = service.chat(user,
                new ChatRequest("What is in this photo?", image, "image/png", history));

        assertThat(result.answer()).isEqualTo("Try this next.");
        server.verify();
    }

    @Test
    void rejectsMalformedImageBeforeCallingGemini() {
        assertThatThrownBy(() -> service.chat(
                user, new ChatRequest("Describe it", "not-base64!", "image/png")))
                .isInstanceOf(ApiException.class)
                .hasMessage("Image content is invalid");

        server.verify();
    }

    @Test
    void mapsGeminiRateLimitToRetryableResponse() {
        server.expect(requestTo(URL)).andRespond(withStatus(HttpStatus.TOO_MANY_REQUESTS));

        assertThatThrownBy(() -> service.chat(user, new ChatRequest("Hello", null, null)))
                .isInstanceOf(ApiException.class)
                .hasMessage("Raju is busy. Please try again shortly.");

        server.verify();
    }

    @Test
    void doesNotCallGeminiWhenDisabledOrMissingApiKey() {
        var disabled = new RajuAiService(rest, "test-api-key", false, "gemini-3.6-flash");
        var missingKey = new RajuAiService(rest, "", true, "gemini-3.6-flash");

        assertThatThrownBy(() -> disabled.chat(user, new ChatRequest("Hello", null, null)))
                .isInstanceOf(ApiException.class)
                .hasMessage("Raju AI is not configured");
        assertThatThrownBy(() -> missingKey.chat(user, new ChatRequest("Hello", null, null)))
                .isInstanceOf(ApiException.class)
                .hasMessage("Raju AI is not configured");

        server.verify();
    }
}
