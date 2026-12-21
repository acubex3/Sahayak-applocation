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

import java.util.List;
import java.util.UUID;

/**
 * Looks up recipients in auth-service and fans admin broadcasts out through notifications-service.
 */
@Component
public class InternalNotificationClient {

    private static final String TOKEN_HEADER = "X-Internal-Token";
    private static final String USER_IDS_PATH = "/internal/v1/users/ids";
    private static final String BROADCAST_PATH = "/internal/v1/notifications/broadcast";

    private record BroadcastBody(List<UUID> userIds, String kind, String title, String body) {
    }

    public record BroadcastResult(int created, boolean pushConfigured, int pushDevices, int pushSent, int pushFailed) {
    }

    private final RestClient auth;
    private final RestClient notifications;
    private final String internalToken;

    public InternalNotificationClient(@Value("${sahayak.auth.base-url}") String authUrl,
                                      @Value("${sahayak.notifications.base-url}") String notificationsUrl,
                                      @Value("${sahayak.internal.token}") String internalToken) {
        this.auth = RestClient.builder().baseUrl(authUrl).build();
        this.notifications = RestClient.builder().baseUrl(notificationsUrl).build();
        this.internalToken = internalToken;
    }

    public List<UUID> userIdsWithRole(String role) {
        ApiResponse<List<UUID>> response;
        try {
            response = auth.get()
                    .uri(uri -> uri.path(USER_IDS_PATH).queryParam("role", role).build())
                    .header(TOKEN_HEADER, internalToken)
                    .retrieve()
                    .body(new ParameterizedTypeReference<ApiResponse<List<UUID>>>() {
                    });
        } catch (RestClientResponseException e) {
            throw new ApiException(HttpStatus.BAD_GATEWAY, "Upstream error from " + USER_IDS_PATH);
        } catch (ResourceAccessException e) {
            throw new ApiException(HttpStatus.SERVICE_UNAVAILABLE, "Upstream service is unavailable");
        }
        if (response == null || response.data() == null) {
            throw new ApiException(HttpStatus.BAD_GATEWAY, "Unexpected response from " + USER_IDS_PATH);
        }
        return response.data();
    }

    public BroadcastResult broadcast(List<UUID> userIds, String kind, String title, String body) {
        ApiResponse<BroadcastResult> response;
        try {
            response = notifications.post()
                    .uri(BROADCAST_PATH)
                    .header(TOKEN_HEADER, internalToken)
                    .body(new BroadcastBody(userIds, kind, title, body))
                    .retrieve()
                    .body(new ParameterizedTypeReference<ApiResponse<BroadcastResult>>() {
                    });
        } catch (RestClientResponseException e) {
            throw new ApiException(HttpStatus.BAD_GATEWAY, "Upstream error from " + BROADCAST_PATH);
        } catch (ResourceAccessException e) {
            throw new ApiException(HttpStatus.SERVICE_UNAVAILABLE, "Notification service is unavailable");
        }
        if (response == null || response.data() == null) {
            throw new ApiException(HttpStatus.BAD_GATEWAY, "Unexpected response from " + BROADCAST_PATH);
        }
        return response.data();
    }
}
