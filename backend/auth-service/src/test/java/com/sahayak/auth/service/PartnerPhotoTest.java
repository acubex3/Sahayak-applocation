package com.sahayak.auth.service;

import com.sahayak.auth.config.SahayakProperties;
import com.sahayak.auth.domain.User;
import com.sahayak.auth.domain.UserRole;
import com.sahayak.auth.repository.UserRepository;
import com.sahayak.common.error.ApiException;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.io.TempDir;
import org.springframework.mock.web.MockMultipartFile;

import java.nio.file.Files;
import java.nio.file.Path;
import java.time.Instant;
import java.util.Optional;
import java.util.UUID;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.when;

class PartnerPhotoTest {

    @TempDir
    Path uploads;

    @Test
    void onlyApprovedPartnerPhotosArePublicAndRemovalStopsAccess() throws Exception {
        User partner = new User(UserRole.SAHAYAK, "Partner", null, "partner@example.test", "hash");
        partner.awaitApproval();
        UserRepository users = mock(UserRepository.class);
        when(users.findById(partner.getId())).thenReturn(Optional.of(partner));
        ProfileService profiles = new ProfileService(users, null, null,
                new SahayakProperties(null, null, null,
                        new SahayakProperties.Storage(uploads.toString()), null, null), null);

        profiles.uploadPhoto(partner.getId(),
                new MockMultipartFile("file", "photo.jpg", "image/jpeg", new byte[]{1, 2, 3}));
        Path photo = uploads.resolve(partner.getPhotoUrl().substring("/uploads/".length()));
        assertThat(Files.exists(photo)).isTrue();
        assertThatThrownBy(() -> profiles.publicPartnerPhoto(partner.getId())).isInstanceOf(ApiException.class);

        partner.approve(Instant.now());
        assertThat(profiles.publicPartnerPhoto(partner.getId()).getFile().toPath()).isEqualTo(photo);
        profiles.removePhoto(partner.getId());
        assertThat(Files.exists(photo)).isFalse();
        assertThatThrownBy(() -> profiles.publicPartnerPhoto(partner.getId())).isInstanceOf(ApiException.class);
    }

    @Test
    void customerPhotoCannotBeViewedAsPartnerPhoto() {
        User customer = new User(UserRole.CUSTOMER, "Customer", null, "customer@example.test", "hash");
        customer.changePhoto("/uploads/" + customer.getId() + "-00000000-0000-0000-0000-000000000000.jpg");
        UserRepository users = mock(UserRepository.class);
        when(users.findById(customer.getId())).thenReturn(Optional.of(customer));
        ProfileService profiles = new ProfileService(users, null, null,
                new SahayakProperties(null, null, null,
                        new SahayakProperties.Storage(uploads.toString()), null, null), null);
        assertThatThrownBy(() -> profiles.publicPartnerPhoto(customer.getId())).isInstanceOf(ApiException.class);
    }

    @Test
    void adminCanOpenOnlyTheSahayaksStoredPrivateIdProof() throws Exception {
        User partner = new User(UserRole.SAHAYAK, "Partner", null, "partner@example.test", "hash");
        String fileName = partner.getId() + "-" + UUID.randomUUID() + ".pdf";
        partner.setPartnerDetails("cleaning", null, null, 1.0, 1.0, "private:" + fileName);
        Path privateDocuments = uploads.resolveSibling("private-documents");
        Files.createDirectories(privateDocuments);
        Path proof = privateDocuments.resolve(fileName);
        Files.write(proof, new byte[]{1, 2, 3});

        UserRepository users = mock(UserRepository.class);
        when(users.findById(partner.getId())).thenReturn(Optional.of(partner));
        ProfileService profiles = new ProfileService(users, null, null,
                new SahayakProperties(null, null, null,
                        new SahayakProperties.Storage(uploads.toString()), null, null), null);

        assertThat(profiles.adminPartnerIdProof(partner.getId()).getFile().toPath()).isEqualTo(proof);
    }

    @Test
    void adminIdProofEndpointRejectsCustomerDocuments() {
        User customer = new User(UserRole.CUSTOMER, "Customer", null, "customer@example.test", "hash");
        customer.setPartnerDetails("cleaning", null, null, 1.0, 1.0,
                "private:" + customer.getId() + "-00000000-0000-0000-0000-000000000000.pdf");
        UserRepository users = mock(UserRepository.class);
        when(users.findById(customer.getId())).thenReturn(Optional.of(customer));
        ProfileService profiles = new ProfileService(users, null, null,
                new SahayakProperties(null, null, null,
                        new SahayakProperties.Storage(uploads.toString()), null, null), null);

        assertThatThrownBy(() -> profiles.adminPartnerIdProof(customer.getId()))
                .isInstanceOf(ApiException.class);
    }
}
