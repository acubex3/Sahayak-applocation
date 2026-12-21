package com.sahayak.admin.service;

import org.junit.jupiter.api.Test;
import org.springframework.mock.web.MockMultipartFile;

import javax.imageio.ImageIO;
import java.awt.image.BufferedImage;
import java.io.ByteArrayOutputStream;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

class HomeBannerAssetServiceTest {
    private final HomeBannerAssetService assets = new HomeBannerAssetService();

    @Test
    void validatesAndResizesPngBeforeStorage() throws Exception {
        BufferedImage source = new BufferedImage(3000, 1500, BufferedImage.TYPE_INT_ARGB);
        ByteArrayOutputStream bytes = new ByteArrayOutputStream();
        ImageIO.write(source, "png", bytes);
        MockMultipartFile file =
                new MockMultipartFile("file", "banner.png", "image/png", bytes.toByteArray());

        var result = assets.compress(file);
        BufferedImage compressed = ImageIO.read(new java.io.ByteArrayInputStream(result.data()));

        assertThat(result.contentType()).isEqualTo("image/png");
        assertThat(compressed.getWidth()).isEqualTo(2048);
        assertThat(compressed.getHeight()).isEqualTo(1024);
    }

    @Test
    void rejectsContentThatDoesNotMatchItsDeclaredImageType() {
        MockMultipartFile file =
                new MockMultipartFile("file", "not-an-image.jpg", "image/jpeg", "not an image".getBytes());

        assertThatThrownBy(() -> assets.compress(file))
                .hasMessageContaining("valid JPEG or PNG");
    }

    @Test
    void rejectsMimeTypeThatDoesNotMatchDecodedImage() throws Exception {
        BufferedImage source = new BufferedImage(10, 10, BufferedImage.TYPE_INT_RGB);
        ByteArrayOutputStream bytes = new ByteArrayOutputStream();
        ImageIO.write(source, "png", bytes);
        MockMultipartFile file =
                new MockMultipartFile("file", "banner.jpg", "image/jpeg", bytes.toByteArray());

        assertThatThrownBy(() -> assets.compress(file))
                .hasMessageContaining("valid JPEG or PNG");
    }
}
