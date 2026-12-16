package com.sahayak.livejobs.config;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.web.client.RestClient;

@Configuration
public class RestClientConfig {

    @Bean
    RestClient authRestClient(RestClient.Builder builder, @Value("${sahayak.auth.base-url}") String baseUrl) {
        return builder.baseUrl(baseUrl).build();
    }

    @Bean
    RestClient catalogueRestClient(RestClient.Builder builder,
                                   @Value("${sahayak.catalogue.base-url}") String baseUrl) {
        return builder.baseUrl(baseUrl).build();
    }

    @Bean
    RestClient bookingRestClient(RestClient.Builder builder,
                                 @Value("${sahayak.booking.base-url}") String baseUrl) {
        return builder.baseUrl(baseUrl).build();
    }

    @Bean
    RestClient adminRestClient(RestClient.Builder builder,
                               @Value("${sahayak.admin.base-url}") String baseUrl) {
        return builder.baseUrl(baseUrl).build();
    }
}
