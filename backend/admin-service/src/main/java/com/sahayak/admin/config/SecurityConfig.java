package com.sahayak.admin.config;

import com.fasterxml.jackson.databind.ObjectMapper;
import com.sahayak.admin.security.AdminAuthFilter;
import com.sahayak.admin.security.AdminJwtService;
import com.sahayak.admin.repository.AdminUserRepository;
import com.sahayak.common.api.ApiResponse;
import jakarta.servlet.http.HttpServletResponse;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.http.MediaType;
import org.springframework.security.config.annotation.web.builders.HttpSecurity;
import org.springframework.security.config.annotation.web.configuration.EnableWebSecurity;
import org.springframework.security.config.annotation.web.configurers.AbstractHttpConfigurer;
import org.springframework.security.config.http.SessionCreationPolicy;
import org.springframework.security.crypto.bcrypt.BCryptPasswordEncoder;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.security.web.SecurityFilterChain;
import org.springframework.security.web.authentication.UsernamePasswordAuthenticationFilter;

import java.io.IOException;

@Configuration
@EnableWebSecurity
public class SecurityConfig {

    @Bean
    public SecurityFilterChain filterChain(HttpSecurity http, AdminJwtService jwt,
                                           AdminUserRepository admins, ObjectMapper mapper)
            throws Exception {
        http
                .csrf(AbstractHttpConfigurer::disable)
                .httpBasic(AbstractHttpConfigurer::disable)
                .formLogin(AbstractHttpConfigurer::disable)
                .sessionManagement(s -> s.sessionCreationPolicy(SessionCreationPolicy.STATELESS))
                .authorizeHttpRequests(auth -> auth
                        .requestMatchers("/internal/v1/app-config/payment").permitAll()
                        .requestMatchers("/app/config", "/api/v1/app/config", "/api/v1/admin/auth/login", "/actuator/health").permitAll()
                        .requestMatchers("/api/v1/home-banners/**", "/api/v1/content-policies").permitAll()
                        .requestMatchers("/api/v1/advertisements/**").permitAll()
                        .anyRequest().hasRole("ADMIN"))
                .exceptionHandling(e -> e.authenticationEntryPoint((request, response, ex) ->
                        writeUnauthorized(response, mapper)))
                .addFilterBefore(new AdminAuthFilter(jwt, admins), UsernamePasswordAuthenticationFilter.class);
        return http.build();
    }

    @Bean
    public PasswordEncoder passwordEncoder() {
        return new BCryptPasswordEncoder();
    }

    private static void writeUnauthorized(HttpServletResponse response, ObjectMapper mapper) throws IOException {
        response.setStatus(HttpServletResponse.SC_UNAUTHORIZED);
        response.setContentType(MediaType.APPLICATION_JSON_VALUE);
        mapper.writeValue(response.getOutputStream(), ApiResponse.error("Please log in to continue"));
    }
}
