package com.sahayak.common.validation;

import com.sahayak.common.error.ApiException;

import java.util.Optional;
import java.util.regex.Pattern;

/**
 * Server-side copies of the rules in the Flutter app's validators.dart.
 * Keep these in sync with the client.
 */
public final class Validation {

    private static final Pattern EMAIL = Pattern.compile("^[^@\\s]+@[^@\\s]+\\.[^@\\s]+$");
    private static final Pattern INDIAN_MOBILE = Pattern.compile("^[6-9]\\d{9}$");
    private static final Pattern REPEATED_CHAR = Pattern.compile("^(.)\\1+$");
    private static final Pattern LETTER = Pattern.compile("[A-Za-z]");
    private static final Pattern DIGIT_OR_SYMBOL = Pattern.compile("[\\d\\W_]");

    private Validation() {
    }

    /** Returns the 10-digit mobile number, or empty if the input is not a valid Indian mobile. */
    public static Optional<String> normalizeIndianMobile(String input) {
        if (input == null) {
            return Optional.empty();
        }
        String v = input.replaceAll("[\\s\\-()]", "");
        if (v.startsWith("+91")) {
            v = v.substring(3);
        } else if (v.length() == 12 && v.startsWith("91")) {
            v = v.substring(2);
        } else if (v.length() == 11 && v.startsWith("0")) {
            v = v.substring(1);
        }
        return INDIAN_MOBILE.matcher(v).matches() ? Optional.of(v) : Optional.empty();
    }

    public static String requireIndianMobile(String input) {
        if (input == null || input.isBlank()) {
            throw ApiException.badRequest("Mobile number is required");
        }
        if (LETTER.matcher(input).find()) {
            throw ApiException.badRequest("Mobile number cannot contain letters");
        }
        return normalizeIndianMobile(input).orElseThrow(() -> ApiException.badRequest(
                "Enter a valid 10-digit Indian mobile number starting with 6, 7, 8 or 9"));
    }

    public static String requireEmail(String input) {
        if (input == null || input.isBlank()) {
            throw ApiException.badRequest("Email is required");
        }
        String v = input.trim();
        if (!EMAIL.matcher(v).matches()) {
            throw ApiException.badRequest("Enter a valid email address");
        }
        return v.toLowerCase();
    }

    public static void requirePassword(String password) {
        if (password == null || password.isEmpty()) {
            throw ApiException.badRequest("Password is required");
        }
        if (password.length() < 8) {
            throw ApiException.badRequest("Password must be at least 8 characters long");
        }
        if (REPEATED_CHAR.matcher(password).matches()) {
            throw ApiException.badRequest("Choose a less predictable password");
        }
        if (!LETTER.matcher(password).find() || !DIGIT_OR_SYMBOL.matcher(password).find()) {
            throw ApiException.badRequest("Include at least one letter and one number or symbol");
        }
    }
}
