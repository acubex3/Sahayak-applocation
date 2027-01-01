package com.sahayak.booking.client;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.google.auth.oauth2.AccessToken;
import com.google.auth.oauth2.GoogleCredentials;
import com.sahayak.common.error.ApiException;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Component;

import java.io.FileInputStream;
import java.io.IOException;
import java.net.URI;
import java.net.URLEncoder;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.nio.charset.StandardCharsets;
import java.time.Duration;
import java.util.List;

@Component
public class GooglePlayBillingClient {

    private static final String PUBLISHER_SCOPE =
            "https://www.googleapis.com/auth/androidpublisher";
    private static final String PUBLISHER_URL =
            "https://androidpublisher.googleapis.com/androidpublisher/v3/applications/";

    public record ProductPurchase(int purchaseState, int consumptionState, String orderId) {
    }

    private final ObjectMapper objectMapper;
    private final String packageName;
    private final String serviceAccountFile;
    private final HttpClient http = HttpClient.newBuilder()
            .connectTimeout(Duration.ofSeconds(10))
            .build();

    public GooglePlayBillingClient(
            ObjectMapper objectMapper,
            @Value("${sahayak.google-play.package-name:com.acubex.sahayak}") String packageName,
            @Value("${sahayak.google-play.service-account-file:}") String serviceAccountFile) {
        this.objectMapper = objectMapper;
        this.packageName = packageName;
        this.serviceAccountFile = serviceAccountFile;
    }

    public ProductPurchase verifyProductPurchase(String productId, String purchaseToken) {
        String path = purchasePath(productId, purchaseToken);
        JsonNode response = send(path, "GET");
        return new ProductPurchase(
                response.path("purchaseState").asInt(-1),
                response.path("consumptionState").asInt(-1),
                response.path("orderId").isTextual() ? response.path("orderId").asText() : null);
    }

    public void consumeProductPurchase(String productId, String purchaseToken) {
        send(purchasePath(productId, purchaseToken) + ":consume", "POST");
    }

    private String purchasePath(String productId, String purchaseToken) {
        return PUBLISHER_URL + encode(packageName) + "/purchases/products/"
                + encode(productId) + "/tokens/" + encode(purchaseToken);
    }

    private JsonNode send(String path, String method) {
        String accessToken = accessToken();
        HttpRequest.Builder request = HttpRequest.newBuilder(URI.create(path))
                .timeout(Duration.ofSeconds(15))
                .header("Authorization", "Bearer " + accessToken)
                .header("Accept", "application/json");
        if ("POST".equals(method)) {
            request.POST(HttpRequest.BodyPublishers.noBody());
        } else {
            request.GET();
        }
        try {
            HttpResponse<String> response = http.send(request.build(),
                    HttpResponse.BodyHandlers.ofString(StandardCharsets.UTF_8));
            if (response.statusCode() == 404 || response.statusCode() == 400) {
                throw ApiException.badRequest("Google Play could not verify this purchase");
            }
            if (response.statusCode() < 200 || response.statusCode() >= 300) {
                throw new ApiException(HttpStatus.SERVICE_UNAVAILABLE,
                        "Google Play purchase verification is unavailable");
            }
            if (response.body().isBlank()) {
                return objectMapper.createObjectNode();
            }
            return objectMapper.readTree(response.body());
        } catch (IOException e) {
            throw new ApiException(HttpStatus.SERVICE_UNAVAILABLE,
                    "Google Play purchase verification is unavailable");
        } catch (InterruptedException e) {
            Thread.currentThread().interrupt();
            throw new ApiException(HttpStatus.SERVICE_UNAVAILABLE,
                    "Google Play purchase verification was interrupted");
        }
    }

    private String accessToken() {
        if (serviceAccountFile == null || serviceAccountFile.isBlank()) {
            throw new ApiException(HttpStatus.SERVICE_UNAVAILABLE,
                    "Google Play purchase verification is not configured");
        }
        try (FileInputStream input = new FileInputStream(serviceAccountFile)) {
            GoogleCredentials credentials = GoogleCredentials.fromStream(input)
                    .createScoped(List.of(PUBLISHER_SCOPE));
            credentials.refreshIfExpired();
            AccessToken token = credentials.getAccessToken();
            if (token == null || token.getTokenValue() == null || token.getTokenValue().isBlank()) {
                throw new ApiException(HttpStatus.SERVICE_UNAVAILABLE,
                        "Google Play purchase verification is not configured");
            }
            return token.getTokenValue();
        } catch (IOException e) {
            throw new ApiException(HttpStatus.SERVICE_UNAVAILABLE,
                    "Google Play purchase verification is not configured");
        }
    }

    private static String encode(String value) {
        return URLEncoder.encode(value, StandardCharsets.UTF_8).replace("+", "%20");
    }
}
