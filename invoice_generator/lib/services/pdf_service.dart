import 'dart:io';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:permission_handler/permission_handler.dart';
import 'package:invoice_generator/models/invoice.dart';

class PdfService {
  static final _currency = NumberFormat.currency(locale: "en_IN", symbol: "");

  /// Builds the PDF document and returns raw bytes.
  static Future<Uint8List> buildPdf(Invoice invoice, {Uint8List? signatureBytes}) async {
    final pdf = pw.Document();

    final pw.ImageProvider? signatureImage = signatureBytes != null
        ? pw.MemoryImage(signatureBytes)
        : null;

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        header: (_) => _header(invoice),
        footer: (_) => _footer(),
        build: (ctx) => [
          pw.SizedBox(height: 16),
          _retailerSection(invoice),
          pw.SizedBox(height: 20),
          _itemsTable(invoice),
          pw.SizedBox(height: 16),
          _totalsSection(invoice),
          pw.SizedBox(height: 24),
          _notes(),
          pw.SizedBox(height: 5, width: 10),
          _sign(signatureImage),
        ],
      ),
    );

    return pdf.save();
  }

  // ── Header ──────────────────────────────────────────────────────────────
  static pw.Widget _header(Invoice invoice) => pw.Column(
    crossAxisAlignment: pw.CrossAxisAlignment.start,
    children: [
      pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                invoice.business.name,
                style: pw.TextStyle(
                  fontSize: 22,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.indigo800,
                ),
              ),
              pw.SizedBox(height: 4),
              pw.Text(invoice.business.address,
                  style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700)),
              // pw.Text('GST: ${invoice.business.gstNumber}',
              //     style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700)),
              pw.Text('${invoice.business.phone}  |  ${invoice.business.email}',
                  style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700)),
            ],
          ),
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.end,
            children: [
              pw.Container(
                padding: const pw.EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: pw.BoxDecoration(
                  color: PdfColors.indigo800,
                  borderRadius: pw.BorderRadius.circular(4),
                ),
                child: pw.Text(
                  'INVOICE',
                  style: pw.TextStyle(
                      color: PdfColors.white,
                      fontSize: 16,
                      fontWeight: pw.FontWeight.bold),
                ),
              ),
              pw.SizedBox(height: 6),
              pw.Text('# ${invoice.id}',
                  style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700)),
              pw.Text(
                'Date: ${DateFormat('dd MMM yyyy').format(invoice.date)}',
                style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700),
              ),
            ],
          ),
        ],
      ),
      pw.Divider(color: PdfColors.indigo200, thickness: 1.5),
    ],
  );

  // ── Retailer ────────────────────────────────────────────────────────────
  static pw.Widget _retailerSection(Invoice invoice) => pw.Container(
    padding: const pw.EdgeInsets.all(12),
    decoration: pw.BoxDecoration(
      color: PdfColors.grey100,
      borderRadius: pw.BorderRadius.circular(6),
    ),
    child: pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text('Bill To',
            style: pw.TextStyle(
                fontSize: 10,
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.indigo700)),
        pw.SizedBox(height: 4),
        pw.Text(invoice.retailerName,
            style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold)),
        pw.Text(invoice.retailerAddress,
            style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700)),
        pw.Text(invoice.retailerPhone,
            style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700)),
      ],
    ),
  );

  // ── Items table ─────────────────────────────────────────────────────────
  static pw.Widget _itemsTable(Invoice invoice) {
    const headerStyle =
    pw.TextStyle(color: PdfColors.white, fontSize: 9);
    final rowStyle = pw.TextStyle(fontSize: 9, color: PdfColors.grey800);
    final altBg = PdfColors.indigo50;

    return pw.TableHelper.fromTextArray(
      headers: ['#', 'Description', 'Qty', 'Unit Price', 'Total'],
      headerStyle: pw.TextStyle(
          color: PdfColors.white, fontSize: 9, fontWeight: pw.FontWeight.bold),
      headerDecoration: const pw.BoxDecoration(color: PdfColors.indigo800),
      headerAlignment: pw.Alignment.centerLeft,
      columnWidths: {
        0: const pw.FixedColumnWidth(24),
        1: const pw.FlexColumnWidth(3),
        2: const pw.FixedColumnWidth(36),
        3: const pw.FixedColumnWidth(72),
        4: const pw.FixedColumnWidth(72),
      },
      cellAlignments: {
        0: pw.Alignment.center,
        1: pw.Alignment.centerLeft,
        2: pw.Alignment.center,
        3: pw.Alignment.centerRight,
        4: pw.Alignment.centerRight,
      },
      rowDecoration: const pw.BoxDecoration(color: PdfColors.white),
      oddRowDecoration: pw.BoxDecoration(color: altBg),
      cellStyle: rowStyle,
      data: List.generate(invoice.items.length, (i) {
        final item = invoice.items[i];
        return [
          '${i + 1}',
          item.description,
          '${item.quantity}',
          _currency.format(item.unitPrice),
          _currency.format(item.total),
        ];
      }),
    );
  }

  // ── Totals ──────────────────────────────────────────────────────────────
  static pw.Widget _totalsSection(Invoice invoice) => pw.Align(
    alignment: pw.Alignment.centerRight,
    child: pw.Container(
      width: 200,
      child: pw.Column(
        children: [
          _totalRow('Subtotal', invoice.subtotal),
          pw.Divider(color: PdfColors.indigo300),
          _totalRow('Grand Total', invoice.grandTotal, bold: true),
        ],
      ),
    ),
  );

  static pw.Widget _totalRow(String label, double amount,
      {bool bold = false}) =>
      pw.Padding(
        padding: const pw.EdgeInsets.symmetric(vertical: 2),
        child: pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text(label,
                style: bold
                    ? pw.TextStyle(
                    fontWeight: pw.FontWeight.bold, fontSize: 10)
                    : const pw.TextStyle(fontSize: 9, color: PdfColors.grey700)),
            pw.Text(_currency.format(amount),
                style: bold
                    ? pw.TextStyle(
                    fontWeight: pw.FontWeight.bold,
                    fontSize: 11,
                    color: PdfColors.indigo800)
                    : const pw.TextStyle(fontSize: 9)),
          ],
        ),
      );

  // ── Footer ──────────────────────────────────────────────────────────────
  static pw.Widget _footer() => pw.Column(
    children: [
      pw.Divider(color: PdfColors.grey300),
      pw.Text(
        'Thank you and visit again - sanjay solutions\n phone: 9550452942, email: karemsanjay6@gmail.com',
        style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey500),
        textAlign: pw.TextAlign.center,
      ),
    ],
  );


  static pw.Widget _sign(pw.ImageProvider? signatureImage) => pw.Column(
    crossAxisAlignment: pw.CrossAxisAlignment.end,
    children: [
      pw.Align(
        alignment: pw.Alignment.centerRight,
        child: signatureImage != null
            ? pw.Container(
          width: 130,
          height: 60,
          child: pw.Image(signatureImage, fit: pw.BoxFit.contain),
        )
            : pw.Container(  // fallback: blank line
          width: 130,
          height: 50,
          decoration: const pw.BoxDecoration(
            border: pw.Border(
              bottom: pw.BorderSide(color: PdfColors.grey400, width: 0.5),
            ),
          ),
        ),
      ),
      pw.SizedBox(height: 4),
      pw.Align(
        alignment: pw.Alignment.centerRight,
        child: pw.Text(
          'Authorized Signature ${DateTime.timestamp()}',
          style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey600),
        ),
      ),
    ],
  );

  static pw.Widget _notes() => pw.Container(
    padding: const pw.EdgeInsets.all(10),
    decoration: pw.BoxDecoration(
      border: pw.Border.all(color: PdfColors.grey300),
      borderRadius: pw.BorderRadius.circular(4),
    ),
    child: pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text('Terms & Notes',
            style: pw.TextStyle(
                fontSize: 9, fontWeight: pw.FontWeight.bold)),
        pw.SizedBox(height: 4),
        pw.Text(
          '1. Payment due within 15 days.\n'
              '2. Goods once sold will not be returned.\n'
              '3. Subject to local jurisdiction.',
          style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey600),
        ),
      ],
    ),
  );

  // ── Save to Downloads ───────────────────────────────────────────────────
  static Future<File?> saveToDownloads(Uint8List bytes, String fileName) async {
    if (Platform.isAndroid) {
      // Android 10+ (API 29+) doesn't need WRITE_EXTERNAL_STORAGE
      if (await Permission.storage.isDenied) {
        final status = await Permission.storage.request();
        if (!status.isGranted) return null;
      }

      // Try external downloads first (visible in Files app)
      Directory? dir;
      try {
        dir = Directory('/storage/emulated/0/Download');
        if (!await dir.exists()) {
          dir = await getExternalStorageDirectory();
        }
      } catch (_) {
        dir = await getApplicationDocumentsDirectory();
      }

      final file = File('${dir!.path}/$fileName');
      await file.writeAsBytes(bytes);
      return file;
    } else {
      // iOS – save in app's Documents (accessible via Files app)
      final dir = await getApplicationDocumentsDirectory();
      final file = File('${dir.path}/$fileName');
      await file.writeAsBytes(bytes);
      return file;
    }
  }
}