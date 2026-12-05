package com.sahayak.common.validation;

import com.sahayak.common.error.ApiException;
import org.junit.jupiter.api.Test;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

class ValidationTest {

    @Test
    void mobileAcceptsCountryCodeAndSeparatorsAndStripsThem() {
        assertThat(Validation.requireIndianMobile("+91 98765-43210")).isEqualTo("9876543210");
        assertThat(Validation.requireIndianMobile("09876543210")).isEqualTo("9876543210");
    }

    @Test
    void mobileRejectsNumbersNotStartingWithIndianMobilePrefix() {
        assertThatThrownBy(() -> Validation.requireIndianMobile("1234567890"))
                .isInstanceOf(ApiException.class);
    }

    @Test
    void passwordRejectsRepeatedCharactersAndMissingDigitOrSymbol() {
        assertThatThrownBy(() -> Validation.requirePassword("aaaaaaaaaa")).isInstanceOf(ApiException.class);
        assertThatThrownBy(() -> Validation.requirePassword("onlyletters")).isInstanceOf(ApiException.class);
        assertThatThrownBy(() -> Validation.requirePassword("Short1!")).isInstanceOf(ApiException.class);
    }

    @Test
    void passwordAcceptsLetterPlusDigitOrSymbol() {
        Validation.requirePassword("Passw0rd!");
        Validation.requirePassword("letters1234");
    }
}
