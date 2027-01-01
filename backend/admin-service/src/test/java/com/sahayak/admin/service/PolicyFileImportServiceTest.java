package com.sahayak.admin.service;

import org.apache.pdfbox.pdmodel.PDDocument;
import org.apache.pdfbox.pdmodel.PDPage;
import org.apache.pdfbox.pdmodel.PDPageContentStream;
import org.apache.pdfbox.pdmodel.font.PDType1Font;
import org.junit.jupiter.api.Test;
import org.springframework.mock.web.MockMultipartFile;
import com.sahayak.common.error.ApiException;

import java.io.ByteArrayOutputStream;
import java.nio.charset.StandardCharsets;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

class PolicyFileImportServiceTest {
    private final PolicyFileImportService imports = new PolicyFileImportService();

    @Test
    void importsUtf8TextAndMarkdownWithoutChangingTheContent() {
        String text = "# Policy\n\n• Respect privacy";
        var file = file("policy.MD", text.getBytes(StandardCharsets.UTF_8));

        var result = imports.extract(file);

        assertThat(result.fileName()).isEqualTo("policy.MD");
        assertThat(result.content()).isEqualTo(text);
    }

    @Test
    void extractsTextFromPdf() throws Exception {
        assertThat(imports.extract(file("policy.pdf", pdfWithText("Policy text from PDF"))).content())
                .contains("Policy text from PDF");
    }

    @Test
    void rejectsUnsupportedTypesInvalidUtf8BinaryAndEmptyDocuments() {
        assertRejected(file("policy.docx", "text".getBytes(StandardCharsets.UTF_8)));
        assertRejected(file("policy.txt", new byte[]{(byte) 0xC3, 0x28}));
        assertRejected(file("policy.md", new byte[]{'a', 0}));
        assertRejected(file("policy.txt", new byte[0]));
    }

    @Test
    void enforcesFileAndExtractedContentLimits() {
        assertRejected(file("large.txt", new byte[5 * 1024 * 1024 + 1]));
        assertRejected(file("large.txt", "x".repeat(200_001).getBytes(StandardCharsets.UTF_8)));
        assertRejected(file("large.pdf", pdfWithText("x".repeat(200_001))));
    }

    @Test
    void rejectsInvalidOrTextlessPdfs() {
        assertRejected(file("broken.pdf", "not a PDF".getBytes(StandardCharsets.UTF_8)));
        assertRejected(file("scan.pdf", pdfWithoutText()));
    }

    private static MockMultipartFile file(String name, byte[] content) {
        return new MockMultipartFile("file", name, "application/octet-stream", content);
    }

    private static void assertRejected(MockMultipartFile file) {
        assertThatThrownBy(() -> new PolicyFileImportService().extract(file))
                .isInstanceOf(ApiException.class);
    }

    private static byte[] pdfWithoutText() {
        try (PDDocument document = new PDDocument(); ByteArrayOutputStream bytes = new ByteArrayOutputStream()) {
            document.addPage(new PDPage());
            document.save(bytes);
            return bytes.toByteArray();
        } catch (Exception ex) {
            throw new AssertionError(ex);
        }
    }

    private static byte[] pdfWithText(String text) {
        try (PDDocument document = new PDDocument(); ByteArrayOutputStream bytes = new ByteArrayOutputStream()) {
            document.addPage(new PDPage());
            try (PDPageContentStream stream = new PDPageContentStream(document, document.getPage(0))) {
                stream.beginText();
                stream.setFont(PDType1Font.HELVETICA, 12);
                stream.newLineAtOffset(50, 700);
                stream.showText(text);
                stream.endText();
            }
            document.save(bytes);
            return bytes.toByteArray();
        } catch (Exception ex) {
            throw new AssertionError(ex);
        }
    }
}
