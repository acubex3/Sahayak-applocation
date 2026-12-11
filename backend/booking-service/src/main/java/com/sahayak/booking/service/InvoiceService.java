package com.sahayak.booking.service;

import com.lowagie.text.Document;
import com.lowagie.text.DocumentException;
import com.lowagie.text.Element;
import com.lowagie.text.Font;
import com.lowagie.text.FontFactory;
import com.lowagie.text.PageSize;
import com.lowagie.text.Paragraph;
import com.lowagie.text.Phrase;
import com.lowagie.text.Rectangle;
import com.lowagie.text.pdf.PdfPCell;
import com.lowagie.text.pdf.PdfPTable;
import com.lowagie.text.pdf.PdfWriter;
import com.sahayak.booking.domain.Booking;
import com.sahayak.booking.domain.BookingStatus;
import com.sahayak.booking.domain.InvoiceSetting;
import com.sahayak.booking.domain.MaterialLine;
import com.sahayak.booking.repository.InvoiceSettingRepository;
import com.sahayak.common.error.ApiException;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.awt.Color;
import java.io.ByteArrayOutputStream;
import java.time.Clock;
import java.time.ZoneId;
import java.time.format.DateTimeFormatter;
import java.util.LinkedHashMap;
import java.util.Locale;
import java.util.Map;

/** Renders the service invoice PDF from a completed booking and the admin-editable template settings. */
@Service
public class InvoiceService {

    private static final Map<String, String> DEFAULTS = new LinkedHashMap<>();
    static {
        DEFAULTS.put("title", "SERVICE INVOICE");
        DEFAULTS.put("companyName", "AcubeX (Platform: SAHAYAK)");
        DEFAULTS.put("companyAddress", "Registered company address - update in admin portal");
        DEFAULTS.put("supportEmail", "support@sahayakservice.com");
        DEFAULTS.put("supportPhone", "");
        DEFAULTS.put("disclaimer", "Issued on behalf of the Independent Service Provider. SAHAYAK (AcubeX) acts solely as the technology booking facilitator.");
        DEFAULTS.put("providerGstin", "Not Registered / N/A");
        DEFAULTS.put("gstEnabled", "false");
        DEFAULTS.put("gstRate", "18");
        DEFAULTS.put("platformGstin", "");
        DEFAULTS.put("footerNote", "This is a computer-generated invoice for services rendered by the independent worker via SAHAYAK.");
    }

    private static final Color GREEN = new Color(0x16, 0x65, 0x34);
    private static final Color LIGHT = new Color(0xDC, 0xFC, 0xE7);
    private static final DateTimeFormatter DATE =
            DateTimeFormatter.ofPattern("dd-MMM-yyyy", Locale.ENGLISH).withZone(ZoneId.of("Asia/Kolkata"));

    private final InvoiceSettingRepository settings;
    private final Clock clock;

    public InvoiceService(InvoiceSettingRepository settings, Clock clock) {
        this.settings = settings;
        this.clock = clock;
    }

    @Transactional(readOnly = true)
    public Map<String, String> template() {
        Map<String, String> result = new LinkedHashMap<>(DEFAULTS);
        settings.findAll().forEach(s -> {
            if (DEFAULTS.containsKey(s.getKey())) {
                result.put(s.getKey(), s.getValue());
            }
        });
        return result;
    }

    @Transactional
    public Map<String, String> updateTemplate(Map<String, String> changes) {
        for (Map.Entry<String, String> e : changes.entrySet()) {
            if (!DEFAULTS.containsKey(e.getKey())) {
                throw ApiException.badRequest("Unknown invoice field: " + e.getKey());
            }
            String value = e.getValue() == null ? "" : e.getValue().trim();
            if (value.length() > 1000) {
                throw ApiException.badRequest("Value too long for " + e.getKey());
            }
            if (e.getKey().equals("gstEnabled") && !value.equals("true") && !value.equals("false")) {
                throw ApiException.badRequest("gstEnabled must be true or false");
            }
            if (e.getKey().equals("gstRate")) {
                try {
                    double rate = Double.parseDouble(value);
                    if (rate < 0 || rate > 50) {
                        throw new NumberFormatException();
                    }
                } catch (NumberFormatException ex) {
                    throw ApiException.badRequest("GST rate must be between 0 and 50");
                }
            }
            InvoiceSetting existing = settings.findById(e.getKey()).orElse(null);
            if (existing == null) {
                settings.save(new InvoiceSetting(e.getKey(), value, clock.instant()));
            } else {
                existing.change(value, clock.instant());
            }
        }
        return template();
    }

    @Transactional(readOnly = true)
    public byte[] render(Booking b) {
        if (b.getStatus() != BookingStatus.COMPLETED) {
            throw ApiException.conflict("Invoice is available once the booking is completed");
        }
        Map<String, String> t = template();
        long service = b.getCompletionServiceAmount() == null ? 0 : b.getCompletionServiceAmount();
        long extra = b.getCompletionAdditionalCharges() == null ? 0 : b.getCompletionAdditionalCharges();
        long materials = b.getMaterials().stream().mapToLong(MaterialLine::getAmount).sum();
        long taxable = service + extra + materials;
        boolean gst = "true".equals(t.get("gstEnabled"));
        double rate = gst ? Double.parseDouble(t.get("gstRate")) : 0;
        long tax = gst ? Math.round(taxable * rate / 100.0) : 0;
        long total = taxable + tax;

        Font h1 = FontFactory.getFont(FontFactory.HELVETICA_BOLD, 20, GREEN);
        Font bold = FontFactory.getFont(FontFactory.HELVETICA_BOLD, 10);
        Font norm = FontFactory.getFont(FontFactory.HELVETICA, 9, new Color(0x37, 0x41, 0x51));
        Font small = FontFactory.getFont(FontFactory.HELVETICA, 8, Color.GRAY);
        Font head = FontFactory.getFont(FontFactory.HELVETICA_BOLD, 9, Color.WHITE);
        Font green = FontFactory.getFont(FontFactory.HELVETICA_BOLD, 10, GREEN);

        try {
            ByteArrayOutputStream out = new ByteArrayOutputStream();
            Document doc = new Document(PageSize.A4, 40, 40, 40, 40);
            PdfWriter.getInstance(doc, out);
            doc.open();

            PdfPTable top = new PdfPTable(new float[] {1, 1});
            top.setWidthPercentage(100);
            PdfPCell left = cell(null, 0);
            left.addElement(new Paragraph("SAHAYAK", FontFactory.getFont(FontFactory.HELVETICA_BOLD, 22, GREEN)));
            left.addElement(new Paragraph("BY ACUBEX - HOME SERVICES", FontFactory.getFont(FontFactory.HELVETICA_BOLD, 7, GREEN)));
            top.addCell(left);
            PdfPCell right = cell(null, 0);
            Paragraph title = new Paragraph(t.get("title"), h1);
            title.setAlignment(Element.ALIGN_RIGHT);
            right.addElement(title);
            Paragraph num = new Paragraph("Invoice No: INV-" + b.getReference(), bold);
            num.setAlignment(Element.ALIGN_RIGHT);
            right.addElement(num);
            Paragraph date = new Paragraph("Date: " + DATE.format(b.getCompletedAt() == null ? clock.instant() : b.getCompletedAt())
                    + "   Status: PAID", norm);
            date.setAlignment(Element.ALIGN_RIGHT);
            right.addElement(date);
            top.addCell(right);
            doc.add(top);

            Paragraph company = new Paragraph();
            company.setSpacingBefore(8);
            company.add(new Phrase(clean(t.get("companyName")) + "\n", bold));
            company.add(new Phrase(clean(t.get("companyAddress")) + "\n", norm));
            String support = "Support: " + clean(t.get("supportEmail"))
                    + (t.get("supportPhone").isBlank() ? "" : " | " + clean(t.get("supportPhone")));
            company.add(new Phrase(support + "\n", norm));
            if (gst && !t.get("platformGstin").isBlank()) {
                company.add(new Phrase("GSTIN: " + clean(t.get("platformGstin")) + "\n", norm));
            }
            doc.add(company);

            PdfPTable note = new PdfPTable(1);
            note.setWidthPercentage(100);
            note.setSpacingBefore(10);
            PdfPCell nc = new PdfPCell(new Phrase(clean(t.get("disclaimer")), FontFactory.getFont(FontFactory.HELVETICA_BOLD, 8, GREEN)));
            nc.setBackgroundColor(LIGHT);
            nc.setBorder(Rectangle.NO_BORDER);
            nc.setPadding(8);
            note.addCell(nc);
            doc.add(note);

            PdfPTable parties = new PdfPTable(new float[] {1, 1});
            parties.setWidthPercentage(100);
            parties.setSpacingBefore(12);
            parties.addCell(party("BILL TO (CUSTOMER)", clean(b.getCustomerName()),
                    (b.getCustomerPhone() == null ? "" : "Phone: +91-" + b.getCustomerPhone() + "\n")
                            + clean(b.getAddress()), head, bold, norm));
            parties.addCell(party("SERVICE PROVIDER (WORKER)", clean(b.getSahayakName()),
                    "Category: " + clean(b.getCategoryName() == null ? b.getSahayakTitle() : b.getCategoryName())
                            + (b.getSahayakPhone() == null ? "" : "\nContact: +91-" + b.getSahayakPhone())
                            + "\nProvider GSTIN: " + clean(t.get("providerGstin")), head, bold, norm));
            doc.add(parties);

            PdfPTable meta = new PdfPTable(new float[] {2, 2, 2});
            meta.setWidthPercentage(100);
            meta.setSpacingBefore(12);
            meta.addCell(shaded("Booking ID: " + b.getReference(), bold));
            meta.addCell(shaded("Completed: " + DATE.format(b.getCompletedAt() == null ? clock.instant() : b.getCompletedAt()), norm));
            meta.addCell(shaded("Payment Status: PAID", green));
            doc.add(meta);

            PdfPTable items = new PdfPTable(new float[] {5, 2});
            items.setWidthPercentage(100);
            items.setSpacingBefore(12);
            items.addCell(headCell("SERVICE & DESCRIPTION", head, Element.ALIGN_LEFT));
            items.addCell(headCell("AMOUNT", head, Element.ALIGN_RIGHT));
            String desc = b.getCompletionWorkDescription() == null ? "" : b.getCompletionWorkDescription();
            PdfPCell svc = new PdfPCell();
            svc.addElement(new Paragraph(clean(b.getService()), bold));
            if (!desc.isBlank()) {
                svc.addElement(new Paragraph(clean(desc), small));
            }
            svc.setPadding(6);
            svc.setBorderColor(Color.LIGHT_GRAY);
            items.addCell(svc);
            items.addCell(amount(service, bold));
            for (MaterialLine m : b.getMaterials()) {
                items.addCell(textCell("Material: " + clean(m.getName()), norm));
                items.addCell(amount(m.getAmount(), norm));
            }
            if (extra > 0) {
                String what = b.getCompletionAdditionalWork() == null || b.getCompletionAdditionalWork().isBlank()
                        ? "" : " (" + clean(b.getCompletionAdditionalWork()) + ")";
                items.addCell(textCell("Additional Charges" + what, norm));
                items.addCell(amount(extra, norm));
            }
            doc.add(items);

            PdfPTable totals = new PdfPTable(new float[] {5, 2});
            totals.setWidthPercentage(100);
            totals.setSpacingBefore(8);
            totals.addCell(plain("Taxable Value", norm, Element.ALIGN_RIGHT));
            totals.addCell(plain(money(taxable), norm, Element.ALIGN_RIGHT));
            totals.addCell(plain(gst ? "GST (" + trimRate(rate) + "%)" : "Taxes (GST)", norm, Element.ALIGN_RIGHT));
            totals.addCell(plain(gst ? money(tax) : "Not Applicable", norm, Element.ALIGN_RIGHT));
            PdfPCell fl = plain("FINAL SERVICE AMOUNT", green, Element.ALIGN_RIGHT);
            fl.setBackgroundColor(LIGHT);
            PdfPCell fv = plain(money(total), green, Element.ALIGN_RIGHT);
            fv.setBackgroundColor(LIGHT);
            totals.addCell(fl);
            totals.addCell(fv);
            doc.add(totals);

            PdfPTable pay = new PdfPTable(1);
            pay.setWidthPercentage(100);
            pay.setSpacingBefore(16);
            pay.addCell(party("PAYMENT INFORMATION", "Paid directly to " + clean(b.getSahayakName()),
                    "Method: Cash / UPI paid directly to the service provider\nAmount paid: " + money(total)
                            + "\nPayment Date: " + DATE.format(b.getCompletedAt() == null ? clock.instant() : b.getCompletedAt())
                            + "\nStatus: PAID", head, bold, norm));
            doc.add(pay);

            Paragraph foot = new Paragraph(clean(t.get("footerNote")) + "\nSAHAYAK by AcubeX | " + clean(t.get("supportEmail")), small);
            foot.setAlignment(Element.ALIGN_CENTER);
            foot.setSpacingBefore(24);
            doc.add(foot);
            doc.close();
            return out.toByteArray();
        } catch (DocumentException e) {
            throw new IllegalStateException("Could not build invoice", e);
        }
    }

    private static String money(long v) {
        return String.format(Locale.ENGLISH, "Rs. %,d.00", v);
    }

    private static String trimRate(double r) {
        return r == Math.floor(r) ? String.valueOf((long) r) : String.valueOf(r);
    }

    // The built-in PDF fonts only cover Latin-1; replace anything else so text never renders as blanks.
    private static String clean(String s) {
        if (s == null) {
            return "";
        }
        StringBuilder sb = new StringBuilder();
        for (char c : s.toCharArray()) {
            sb.append(c < 256 ? c : '?');
        }
        return sb.toString();
    }

    private static PdfPCell cell(String text, int border) {
        PdfPCell c = new PdfPCell();
        c.setBorder(border);
        return c;
    }

    private static PdfPCell party(String heading, String name, String body, Font head, Font bold, Font norm) {
        PdfPTable inner = new PdfPTable(1);
        PdfPCell h = new PdfPCell(new Phrase(heading, FontFactory.getFont(FontFactory.HELVETICA_BOLD, 9, GREEN)));
        h.setBackgroundColor(LIGHT);
        h.setBorder(Rectangle.NO_BORDER);
        h.setPadding(6);
        inner.addCell(h);
        PdfPCell b = new PdfPCell();
        b.addElement(new Paragraph(name, bold));
        b.addElement(new Paragraph(body, norm));
        b.setBorderColor(Color.LIGHT_GRAY);
        b.setPadding(6);
        inner.addCell(b);
        PdfPCell wrap = new PdfPCell(inner);
        wrap.setBorder(Rectangle.NO_BORDER);
        wrap.setPadding(3);
        return wrap;
    }

    private static PdfPCell shaded(String text, Font f) {
        PdfPCell c = new PdfPCell(new Phrase(text, f));
        c.setBackgroundColor(new Color(0xF3, 0xF4, 0xF6));
        c.setBorder(Rectangle.NO_BORDER);
        c.setPadding(8);
        return c;
    }

    private static PdfPCell headCell(String text, Font f, int align) {
        PdfPCell c = new PdfPCell(new Phrase(text, f));
        c.setBackgroundColor(GREEN);
        c.setBorder(Rectangle.NO_BORDER);
        c.setPadding(8);
        c.setHorizontalAlignment(align);
        return c;
    }

    private static PdfPCell textCell(String text, Font f) {
        PdfPCell c = new PdfPCell(new Phrase(text, f));
        c.setPadding(6);
        c.setBorderColor(Color.LIGHT_GRAY);
        return c;
    }

    private static PdfPCell amount(long v, Font f) {
        PdfPCell c = new PdfPCell(new Phrase(money(v), f));
        c.setPadding(6);
        c.setHorizontalAlignment(Element.ALIGN_RIGHT);
        c.setBorderColor(Color.LIGHT_GRAY);
        return c;
    }

    private static PdfPCell plain(String text, Font f, int align) {
        PdfPCell c = new PdfPCell(new Phrase(text, f));
        c.setBorder(Rectangle.NO_BORDER);
        c.setPadding(5);
        c.setHorizontalAlignment(align);
        return c;
    }
}
