package com.sahayak.catalogue.config;

import org.springframework.boot.context.properties.ConfigurationProperties;

@ConfigurationProperties(prefix = "sahayak")
public record CatalogueProperties(Jwt jwt) {

    public record Jwt(String secret) {
    }
}
