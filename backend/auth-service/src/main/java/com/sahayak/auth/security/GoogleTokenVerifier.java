package com.sahayak.auth.security;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.sahayak.auth.config.SahayakProperties;
import com.sahayak.common.error.ApiException;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Component;

import java.io.IOException;
import java.net.URI;
import java.net.URLEncoder;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.nio.charset.StandardCharsets;
import java.time.Duration;
import java.util.Set;

/** Verifies Google ID tokens with Google's tokeninfo endpoint and checks they were issued for this app. */
@Component
public class GoogleTokenVerifier {

    private static final URI TOKEN_INFO = URI.create("https://oauth2.googleapis.com/tokeninfo");
    private static final Set<String> ISSUERS = Set.of("accounts.google.com", "https://accounts.google.com");

    private final String clientId;
    private final ObjectMapper objectMapper;
    private final HttpClient httpClient = HttpClient.newBuilder().connectTimeout(Duration.ofSeconds(5)).build();

    public GoogleTokenVerifier(SahayakProperties properties, ObjectMapper objectMapper) {
        this.clientId = properties.google().clientId();
        this.objectMapper = objectMapper;
    }

    public GoogleIdentity verify(String idToken) {
        JsonNode claims = fetchClaims(idToken);
        if (!clientId.equals(text(claims, "aud"))) {
            throw ApiException.unauthorized("Google sign-in token was issued for a different app");
        }
        if (!ISSUERS.contains(text(claims, "iss"))) {
            throw ApiException.unauthorized("Google sign-in token issuer is not valid");
        }
        if (!"true".equals(text(claims, "email_verified"))) {
            throw ApiException.unauthorized("Your Google email address is not verified");
        }
        String sub = text(claims, "sub");
        String email = text(claims, "email");
        if (sub == null || email == null) {
            throw ApiException.unauthorized("Google sign-in token is missing account details");
        }
        return new GoogleIdentity(sub, email.trim().toLowerCase(), text(claims, "name"));
    }

    private JsonNode fetchClaims(String idToken) {
        String query = "id_token=" + URLEncoder.encode(idToken, StandardCharsets.UTF_8);
        HttpRequest request = HttpRequest.newBuilder(URI.create(TOKEN_INFO + "?" + query))
                .timeout(Duration.ofSeconds(10))
                .GET()
                .build();
        try {
            HttpResponse<String> response = httpClient.send(request, HttpResponse.BodyHandlers.ofString());
            if (response.statusCode() != 200) {
                throw ApiException.unauthorized("Google sign-in token is invalid or expired");
            }
            return objectMapper.readTree(response.body());
        } catch (IOException e) {
            throw new ApiException(HttpStatus.SERVICE_UNAVAILABLE, "Google sign-in is temporarily unavailable");
        } catch (InterruptedException e) {
            Thread.currentThread().interrupt();
            throw new ApiException(HttpStatus.SERVICE_UNAVAILABLE, "Google sign-in is temporarily unavailable");
        }
    }

    private static String text(JsonNode node, String field) {
        JsonNode value = node.get(field);
        return value == null || value.isNull() || value.asText().isBlank() ? null : value.asText();
    }

    public record GoogleIdentity(String sub, String email, String name) {
    }
}
