package com.sahayak.admin.service;

import com.sahayak.admin.client.AuthPartnerClient;
import com.sahayak.admin.client.CatalogueListingClient;
import com.sahayak.admin.client.InternalCountClients;
import com.sahayak.admin.repository.AdminActivityRepository;
import com.sahayak.admin.security.AdminJwtService.AdminPrincipal;
import org.junit.jupiter.api.Test;
import org.mockito.InOrder;

import java.util.UUID;

import static org.mockito.Mockito.inOrder;
import static org.mockito.Mockito.mock;

class PartnerAdminServiceTest {

    @Test
    void removesCatalogueListingBeforeErasingPartnerAccount() {
        AuthPartnerClient partners = mock(AuthPartnerClient.class);
        CatalogueListingClient listings = mock(CatalogueListingClient.class);
        PartnerAdminService service = new PartnerAdminService(
                partners,
                listings,
                mock(AdminActivityRepository.class),
                mock(InternalCountClients.class));
        UUID partnerId = UUID.randomUUID();

        service.erase(new AdminPrincipal(UUID.randomUUID(), "admin@sahayak.test"), partnerId);

        InOrder calls = inOrder(listings, partners);
        calls.verify(listings).unpublish(partnerId.toString());
        calls.verify(partners).erase(partnerId);
    }
}
