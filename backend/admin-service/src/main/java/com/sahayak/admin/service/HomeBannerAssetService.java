package com.sahayak.admin.service;

import com.sahayak.common.error.ApiException;
import org.springframework.stereotype.Service;
import org.springframework.web.multipart.MultipartFile;

import javax.imageio.ImageIO;
import javax.imageio.ImageReader;
import javax.imageio.ImageWriteParam;
import javax.imageio.ImageWriter;
import javax.imageio.stream.ImageInputStream;
import javax.imageio.stream.ImageOutputStream;
import java.awt.Color;
import java.awt.Graphics2D;
import java.awt.RenderingHints;
import java.awt.image.BufferedImage;
import java.io.ByteArrayInputStream;
import java.io.ByteArrayOutputStream;
import java.io.IOException;
import java.util.Iterator;
import java.util.Locale;

@Service
public class HomeBannerAssetService {
    private static final long MAX_IMAGE_BYTES = 5L * 1024 * 1024;
    private static final long MAX_IMAGE_PIXELS = 40_000_000L;
    private static final int MAX_IMAGE_EDGE = 2048;

    public CompressedImage compress(MultipartFile file) {
        if (file == null || file.isEmpty() || file.getSize() > MAX_IMAGE_BYTES) {
            throw ApiException.badRequest("Choose a Home Banner image up to 5 MB");
        }
        try {
            byte[] input = file.getBytes();
            try (ImageInputStream imageInput = ImageIO.createImageInputStream(new ByteArrayInputStream(input))) {
                if (imageInput == null) throw invalidImage();
                Iterator<ImageReader> readers = ImageIO.getImageReaders(imageInput);
                if (!readers.hasNext()) throw invalidImage();
                ImageReader reader = readers.next();
                try {
                    reader.setInput(imageInput, true, true);
                    String format = reader.getFormatName().toLowerCase(Locale.ROOT);
                    if (!format.equals("jpeg") && !format.equals("jpg") && !format.equals("png")) {
                        throw invalidImage();
                    }
                    String expectedType = format.equals("png") ? "image/png" : "image/jpeg";
                    if (!expectedType.equalsIgnoreCase(file.getContentType())) throw invalidImage();
                    int width = reader.getWidth(0);
                    int height = reader.getHeight(0);
                    if (width <= 0 || height <= 0 || (long) width * height > MAX_IMAGE_PIXELS) {
                        throw ApiException.badRequest("Home Banner images must contain at most 40 megapixels");
                    }
                    BufferedImage source = reader.read(0);
                    if (source == null) throw invalidImage();
                    BufferedImage resized = resize(source, width, height, format.equals("png"));
                    byte[] compressed = encode(resized, format.equals("png"));
                    if (compressed.length > MAX_IMAGE_BYTES) {
                        throw ApiException.badRequest("Compressed Home Banner image exceeds 5 MB");
                    }
                    return new CompressedImage(compressed, expectedType);
                } finally {
                    reader.dispose();
                }
            }
        } catch (IOException ex) {
            throw ApiException.badRequest("Home Banner image could not be decoded");
        }
    }

    private static BufferedImage resize(BufferedImage source, int width, int height, boolean preserveAlpha) {
        double scale = Math.min(1.0, (double) MAX_IMAGE_EDGE / Math.max(width, height));
        int targetWidth = Math.max(1, (int) Math.round(width * scale));
        int targetHeight = Math.max(1, (int) Math.round(height * scale));
        int type = preserveAlpha ? BufferedImage.TYPE_INT_ARGB : BufferedImage.TYPE_INT_RGB;
        BufferedImage target = new BufferedImage(targetWidth, targetHeight, type);
        Graphics2D graphics = target.createGraphics();
        try {
            if (!preserveAlpha) {
                graphics.setColor(Color.WHITE);
                graphics.fillRect(0, 0, targetWidth, targetHeight);
            }
            graphics.setRenderingHint(RenderingHints.KEY_INTERPOLATION,
                    RenderingHints.VALUE_INTERPOLATION_BILINEAR);
            graphics.drawImage(source, 0, 0, targetWidth, targetHeight, null);
        } finally {
            graphics.dispose();
        }
        return target;
    }

    private static byte[] encode(BufferedImage image, boolean png) throws IOException {
        String format = png ? "png" : "jpeg";
        Iterator<ImageWriter> writers = ImageIO.getImageWritersByFormatName(format);
        if (!writers.hasNext()) throw new IOException("Image encoder is unavailable");
        ImageWriter writer = writers.next();
        try (ByteArrayOutputStream output = new ByteArrayOutputStream();
             ImageOutputStream imageOutput = ImageIO.createImageOutputStream(output)) {
            writer.setOutput(imageOutput);
            ImageWriteParam parameters = writer.getDefaultWriteParam();
            if (!png && parameters.canWriteCompressed()) {
                parameters.setCompressionMode(ImageWriteParam.MODE_EXPLICIT);
                parameters.setCompressionQuality(0.82f);
            }
            writer.write(null, new javax.imageio.IIOImage(image, null, null), parameters);
            imageOutput.flush();
            return output.toByteArray();
        } finally {
            writer.dispose();
        }
    }

    private static ApiException invalidImage() {
        return ApiException.badRequest("Upload a valid JPEG or PNG Home Banner image");
    }

    public record CompressedImage(byte[] data, String contentType) {
    }
}
