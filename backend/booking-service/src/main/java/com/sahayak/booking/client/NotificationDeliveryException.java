package com.sahayak.booking.client;

/** A failed notification delivery. {@code retryable} is false when retrying the same message cannot succeed. */
public class NotificationDeliveryException extends RuntimeException {

    private final boolean retryable;

    public NotificationDeliveryException(boolean retryable, String message, Throwable cause) {
        super(message, cause);
        this.retryable = retryable;
    }

    public boolean retryable() {
        return retryable;
    }
}
