package com.sahayak.admin.service;

import com.sahayak.common.error.ApiException;
import org.apache.pdfbox.pdmodel.PDDocument;
import org.apache.pdfbox.text.PDFTextStripper;
import org.springframework.stereotype.Service;
import org.springframework.web.multipart.MultipartFile;

import java.io.IOException;
import java.nio.ByteBuffer;
import java.nio.charset.CharacterCodingException;
import java.nio.charset.CodingErrorAction;
import java.nio.charset.StandardCharsets;
import java.util.Locale;
import java.io.Writer;

@Service
public class PolicyFileImportService {
    private static final int MAX_FILE_BYTES = 5 * 1024 * 1024;
    private static final int MAX_CONTENT_CHARACTERS = 200_000;

    public record ImportedFile(String fileName, String content) {}

    public ImportedFile extract(MultipartFile file) {
        if (file == null || file.isEmpty()) {
            throw ApiException.badRequest("Choose a non-empty PDF, TXT or Markdown file");
        }
        if (file.getSize() > MAX_FILE_BYTES) {
            throw ApiException.badRequest("Policy import files must be at most 5 MiB");
        }

        String fileName = safeFileName(file.getOriginalFilename());
        String extension = extension(fileName);
        if (!extension.equals("pdf") && !extension.equals("txt")
                && !extension.equals("md") && !extension.equals("markdown")) {
            throw ApiException.badRequest("Only PDF, TXT and Markdown files are supported");
        }

        try {
            byte[] bytes;
            try (var input = file.getInputStream()) {
                bytes = input.readNBytes(MAX_FILE_BYTES + 1);
            }
            if (bytes.length == 0) {
                throw ApiException.badRequest("Choose a non-empty PDF, TXT or Markdown file");
            }
            if (bytes.length > MAX_FILE_BYTES) {
                throw ApiException.badRequest("Policy import files must be at most 5 MiB");
            }
            String content = extension.equals("pdf") ? extractPdf(bytes) : decodeText(bytes);
            if (content.length() > MAX_CONTENT_CHARACTERS) {
                throw ApiException.badRequest("Extracted policy content must be at most 200000 characters");
            }
            if (content.isBlank()) {
                throw ApiException.badRequest("The selected file contains no extractable text");
            }
            return new ImportedFile(fileName, content);
        } catch (ContentTooLongException ex) {
            throw ApiException.badRequest("Extracted policy content must be at most 200000 characters");
        } catch (IOException ex) {
            throw ApiException.badRequest("The selected file is invalid or its text could not be extracted");
        }
    }

    private static String extractPdf(byte[] bytes) throws IOException {
        try (PDDocument document = PDDocument.load(bytes)) {
            if (document.isEncrypted()) {
                throw ApiException.badRequest("Encrypted PDF files are not supported");
            }
            LimitedTextWriter writer = new LimitedTextWriter();
            new PDFTextStripper().writeText(document, writer);
            String text = writer.content().replace('\f', '\n');
            validateTextCharacters(text);
            return text;
        }
    }

    private static String decodeText(byte[] bytes) {
        try {
            String text = StandardCharsets.UTF_8.newDecoder()
                    .onMalformedInput(CodingErrorAction.REPORT)
                    .onUnmappableCharacter(CodingErrorAction.REPORT)
                    .decode(ByteBuffer.wrap(bytes)).toString();
            if (!text.isEmpty() && text.charAt(0) == '\uFEFF') text = text.substring(1);
            validateTextCharacters(text);
            return text;
        } catch (CharacterCodingException ex) {
            throw ApiException.badRequest("TXT and Markdown files must contain valid UTF-8 text");
        }
    }

    private static void validateTextCharacters(String text) {
        if (text.codePoints().anyMatch(codePoint -> Character.isISOControl(codePoint)
                && codePoint != '\t' && codePoint != '\n' && codePoint != '\r')) {
            throw ApiException.badRequest("The selected file does not contain plain text");
        }
    }

    private static String safeFileName(String original) {
        if (original == null || original.isBlank()) {
            throw ApiException.badRequest("The uploaded file must have a file name");
        }
        String name = original.replace('\\', '/');
        name = name.substring(name.lastIndexOf('/') + 1);
        if (name.isBlank()) throw ApiException.badRequest("The uploaded file must have a file name");
        return name;
    }

    private static String extension(String fileName) {
        int dot = fileName.lastIndexOf('.');
        return dot < 0 ? "" : fileName.substring(dot + 1).toLowerCase(Locale.ROOT);
    }

    private static final class ContentTooLongException extends IOException {}

    private static final class LimitedTextWriter extends Writer {
        private final StringBuilder content = new StringBuilder();

        @Override
        public void write(char[] chars, int offset, int length) throws IOException {
            if (content.length() + length > MAX_CONTENT_CHARACTERS) throw new ContentTooLongException();
            content.append(chars, offset, length);
        }

        @Override
        public void write(int character) throws IOException {
            if (content.length() == MAX_CONTENT_CHARACTERS) throw new ContentTooLongException();
            content.append((char) character);
        }

        @Override
        public void flush() {}

        @Override
        public void close() {}

        String content() {
            return content.toString();
        }
    }
}
