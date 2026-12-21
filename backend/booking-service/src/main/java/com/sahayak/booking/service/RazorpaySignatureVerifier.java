package com.sahayak.booking.service;

import javax.crypto.Mac;
import javax.crypto.spec.SecretKeySpec;
import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.util.HexFormat;

public final class RazorpaySignatureVerifier {
    private RazorpaySignatureVerifier() {
    }

    public static boolean matches(String secret, String orderId, String paymentId, String signature) {
        if (secret == null || secret.isBlank() || orderId == null || paymentId == null
                || signature == null || !signature.matches("[0-9a-fA-F]{64}")) {
            return false;
        }
        return matchesPayload(secret, orderId + "|" + paymentId, signature);
    }

    public static boolean matchesWebhook(String secret, String payload, String signature) {
        if (secret == null || secret.isBlank() || payload == null
                || signature == null || !signature.matches("[0-9a-fA-F]{64}")) {
            return false;
        }
        return matchesPayload(secret, payload, signature);
    }

    private static boolean matchesPayload(String secret, String payload, String signature) {
        try {
            Mac mac = Mac.getInstance("HmacSHA256");
            mac.init(new SecretKeySpec(secret.getBytes(StandardCharsets.UTF_8), "HmacSHA256"));
            byte[] expected = mac.doFinal(payload.getBytes(StandardCharsets.UTF_8));
            byte[] provided = HexFormat.of().parseHex(signature);
            return MessageDigest.isEqual(expected, provided);
        } catch (Exception ex) {
            return false;
        }
    }
}
