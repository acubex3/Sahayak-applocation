package com.sahayak.auth.service;

import com.sahayak.common.error.ApiException;

import java.time.LocalDate;
import java.time.Period;

/** Shared DPDP rules: the age gate and the policy version recorded with each consent. */
public final class PrivacyRules {

    public static final String POLICY_VERSION = "2026-01";
    public static final int MINIMUM_AGE = 18;
    /** Grievances must be answered within this many days; the in-app promise and the reminder both use it. */
    public static final int GRIEVANCE_RESPONSE_DAYS = 7;

    private PrivacyRules() {
    }

    public static LocalDate requireAdult(LocalDate dateOfBirth) {
        if (dateOfBirth == null) {
            throw ApiException.badRequest("Date of birth is required");
        }
        LocalDate today = LocalDate.now();
        if (dateOfBirth.isAfter(today)) {
            throw ApiException.badRequest("Date of birth cannot be in the future");
        }
        if (Period.between(dateOfBirth, today).getYears() < MINIMUM_AGE) {
            throw ApiException.badRequest("You must be " + MINIMUM_AGE + " or older to use Sahayak");
        }
        return dateOfBirth;
    }
}
