package com.sahayak.admin.client;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.sahayak.common.error.ApiException;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Component;
import org.springframework.web.client.ResourceAccessException;
import org.springframework.web.client.RestClient;
import org.springframework.web.client.RestClientResponseException;

import java.util.List;

@Component
public class LiveJobsCategoryClient {
    private final RestClient rest;
    private final String token;
    private final ObjectMapper mapper;

    public LiveJobsCategoryClient(@Value("${sahayak.live-jobs.base-url}") String baseUrl,
                                  @Value("${sahayak.internal.token}") String token,
                                  ObjectMapper mapper) {
        this.rest = RestClient.builder().baseUrl(baseUrl).build();
        this.token = token;
        this.mapper = mapper;
    }

    public JsonNode importCategories(List<String> names) {
        try {
            var response = rest.post().uri("/internal/v1/admin/live-job-categories/import")
                    .header("X-Internal-Token", token)
                    .body(new ImportRequest(names))
                    .retrieve().body(JsonNode.class);
            if (response == null || !response.path("success").asBoolean()
                    || response.path("data").isMissingNode()) {
                throw new ApiException(HttpStatus.BAD_GATEWAY, "Unexpected response from Live Jobs service");
            }
            return response.path("data");
        } catch (RestClientResponseException error) {
            HttpStatus status = HttpStatus.resolve(error.getStatusCode().value());
            if (status == HttpStatus.BAD_REQUEST || status == HttpStatus.CONFLICT) {
                String message = "Live Jobs service rejected the category import";
                try {
                    String upstream = mapper.readTree(error.getResponseBodyAsString()).path("message").asText("");
                    if (!upstream.isBlank()) message = upstream;
                } catch (Exception ignored) {
                    // Retain a safe fallback for non-JSON upstream errors.
                }
                throw new ApiException(status, message);
            }
            throw new ApiException(HttpStatus.BAD_GATEWAY, "Live Jobs service error");
        } catch (ResourceAccessException error) {
            throw new ApiException(HttpStatus.SERVICE_UNAVAILABLE, "Live Jobs service is unavailable");
        }
    }

    private record ImportRequest(List<String> names) {
    }
}
