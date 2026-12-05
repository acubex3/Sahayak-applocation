package com.sahayak.booking.config;

import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.web.client.RestClient;

@Configuration
public class ClientConfig {

    @Bean
    public RestClient catalogueRestClient(RestClient.Builder builder, BookingProperties properties) {
        return builder.baseUrl(properties.catalogue().baseUrl()).build();
    }

    @Bean
    public RestClient notificationsRestClient(RestClient.Builder builder, BookingProperties properties) {
        return builder.baseUrl(properties.notifications().baseUrl()).build();
    }
}
