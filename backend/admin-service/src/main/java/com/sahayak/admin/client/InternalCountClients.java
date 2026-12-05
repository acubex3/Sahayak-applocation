package com.sahayak.admin.client;

import com.sahayak.common.api.ApiResponse;
import com.sahayak.common.error.ApiException;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.core.ParameterizedTypeReference;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Component;
import org.springframework.web.client.ResourceAccessException;
import org.springframework.web.client.RestClient;
import org.springframework.web.client.RestClientResponseException;

/**
 * Reads dashboard counts from auth-service and booking-service internal endpoints.
 */
@Component
public class InternalCountClients {

    private static final String TOKEN_HEADER = "X-Internal-Token";

    public record UserSummary(long customers, long sahayaks) {
    }

    public record BookingSummary(long total, long active, long completed, long cancelled) {
    }

    private final RestClient auth;
    private final RestClient booking;
    private final String internalToken;

    public InternalCountClients(@Value("${sahayak.auth.base-url}") String authUrl,
                                @Value("${sahayak.booking.base-url}") String bookingUrl,
                                @Value("${sahayak.internal.token}") String internalToken) {
        this.auth = RestClient.builder().baseUrl(authUrl).build();
        this.booking = RestClient.builder().baseUrl(bookingUrl).build();
        this.internalToken = internalToken;
    }

    public UserSummary userSummary() {
        return get(auth, "/internal/v1/users/summary",
                new ParameterizedTypeReference<ApiResponse<UserSummary>>() {
                });
    }

    public BookingSummary bookingSummary() {
        return get(booking, "/internal/v1/bookings/summary",
                new ParameterizedTypeReference<ApiResponse<BookingSummary>>() {
                });
    }

    private <T> T get(RestClient client, String path, ParameterizedTypeReference<ApiResponse<T>> type) {
        try {
            ApiResponse<T> response = client.get()
                    .uri(path)
                    .header(TOKEN_HEADER, internalToken)
                    .retrieve()
                    .body(type);
            if (response == null || response.data() == null) {
                throw new ApiException(HttpStatus.BAD_GATEWAY, "Unexpected response from " + path);
            }
            return response.data();
        } catch (RestClientResponseException e) {
            throw new ApiException(HttpStatus.BAD_GATEWAY, "Upstream error from " + path);
        } catch (ResourceAccessException e) {
            throw new ApiException(HttpStatus.SERVICE_UNAVAILABLE, "Upstream service is unavailable");
        }
    }
}
