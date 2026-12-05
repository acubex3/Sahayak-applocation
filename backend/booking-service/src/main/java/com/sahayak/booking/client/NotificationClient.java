package com.sahayak.booking.client;

import com.sahayak.booking.config.BookingProperties;
import org.springframework.stereotype.Component;
import org.springframework.web.client.HttpServerErrorException;
import org.springframework.web.client.ResourceAccessException;
import org.springframework.web.client.RestClient;
import org.springframework.web.client.RestClientException;

import java.util.UUID;

/**
 * Makes a single delivery attempt to the notifications service. Retrying is the outbox relay's job.
 */
@Component
public class NotificationClient {

    public enum Kind {
        BOOKING("booking"), UPDATE("update"), JOB_ALERT("jobAlert");

        private final String wire;

        Kind(String wire) {
            this.wire = wire;
        }

        public String wire() {
            return wire;
        }
    }

    public record Request(UUID userId, String kind, String title, String body, UUID bookingId) {
    }

    private final RestClient restClient;
    private final String internalToken;

    public NotificationClient(RestClient notificationsRestClient, BookingProperties properties) {
        this.restClient = notificationsRestClient;
        this.internalToken = properties.notifications().internalToken();
    }

    /** Blank token disables notifications entirely (local development). */
    public boolean enabled() {
        return internalToken != null && !internalToken.isBlank();
    }

    public void deliver(Request request) {
        try {
            restClient.post()
                    .uri("/internal/v1/notifications")
                    .header("X-Internal-Token", internalToken)
                    .body(request)
                    .retrieve()
                    .toBodilessEntity();
        } catch (HttpServerErrorException | ResourceAccessException ex) {
            // Connection refused, timeout or 5xx: the service may recover, so retry later.
            throw new NotificationDeliveryException(true, ex.getMessage(), ex);
        } catch (RestClientException ex) {
            // For example 4xx from a bad token or payload: retrying the same message will not help.
            throw new NotificationDeliveryException(false, ex.getMessage(), ex);
        }
    }
}
