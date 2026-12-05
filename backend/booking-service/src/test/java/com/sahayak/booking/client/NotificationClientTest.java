package com.sahayak.booking.client;

import com.sahayak.booking.client.NotificationClient.Request;
import com.sahayak.booking.config.BookingProperties;
import org.junit.jupiter.api.Test;
import org.springframework.test.web.client.MockRestServiceServer;
import org.springframework.web.client.RestClient;

import java.util.UUID;

import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.springframework.test.web.client.ExpectedCount.once;
import static org.springframework.test.web.client.match.MockRestRequestMatchers.requestTo;
import static org.springframework.test.web.client.response.MockRestResponseCreators.withServerError;
import static org.springframework.test.web.client.response.MockRestResponseCreators.withSuccess;
import static org.springframework.test.web.client.response.MockRestResponseCreators.withUnauthorizedRequest;

class NotificationClientTest {

    private static final String URL = "http://notifications/internal/v1/notifications";

    private final RestClient.Builder builder = RestClient.builder().baseUrl("http://notifications");
    private final MockRestServiceServer server = MockRestServiceServer.bindTo(builder).build();
    private final NotificationClient client = new NotificationClient(builder.build(),
            new BookingProperties(null, null, new BookingProperties.Notifications("http://notifications", "token"), null));

    @Test
    void transientServerErrorIsRetryable() {
        server.expect(requestTo(URL)).andRespond(withServerError());

        NotificationDeliveryException ex = assertThrows(NotificationDeliveryException.class,
                () -> client.deliver(request()));

        assertTrue(ex.retryable());
        server.verify();
    }

    @Test
    void clientErrorIsNotRetryable() {
        server.expect(requestTo(URL)).andRespond(withUnauthorizedRequest());

        NotificationDeliveryException ex = assertThrows(NotificationDeliveryException.class,
                () -> client.deliver(request()));

        assertFalse(ex.retryable());
        server.verify();
    }

    @Test
    void successfulDeliveryMakesExactlyOneRequest() {
        server.expect(once(), requestTo(URL)).andRespond(withSuccess());

        client.deliver(request());

        server.verify();
    }

    private static Request request() {
        return new Request(UUID.randomUUID(), "booking", "t", "b", UUID.randomUUID());
    }
}

