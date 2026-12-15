import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../models/bank_transaction.dart';
import '../../models/invoice_item.dart';
import '../../models/virtual_card.dart';
import '../utils/currency_formatter.dart';

/// Builds printable PDFs (receipts, card statements, invoices) entirely
/// on-device with the `pdf` package, then hands them to `printing` /
/// `share_plus` from the UI layer.
class PdfService {
  static String _money(double amount, String currencyCode) =>
      CurrencyFormatter.format(amount, currencyCode);

  static String _date(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    return '$day/$month/${date.year}';
  }

  static pw.Widget _header(String appName, String title) {
    return pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: [
        pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(appName.toUpperCase(),
                style: pw.Theme.of(pw.Context()).header1.copyWith(fontSize: 22)),
            pw.Text(title, style: pw.Theme.of(pw.Context()).header3),
          ],
        ),
        pw.Text('OFFLINE SIMULATOR',
            style: pw.Theme.of(pw.Context()).header4.copyWith(color: PdfColors.grey700)),
      ],
    );
  }

  static pw.Widget _divider() => pw.Divider(color: PdfColors.grey400, thickness: 0.5);

  static pw.Widget _row(String label, String value, {bool bold = false}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 3),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(label, style: pw.TextStyle(color: PdfColors.grey700)),
          pw.Text(value,
              style: pw.TextStyle(fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal)),
        ],
      ),
    );
  }

  /// Payment receipt PDF.
  static Future<Uint8List> buildReceiptPdf({
    required String appName,
    required BankTransaction transaction,
    required String currencyCode,
    required String fromLabel,
    required String toLabel,
  }) async {
    final doc = pw.Document();
    doc.addPage(
      pw.Page(
        build: (context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              _header(appName, 'Payment Receipt'),
              pw.SizedBox(height: 16),
              _divider(),
              pw.SizedBox(height: 12),
              pw.Center(
                child: pw.Text(
                  _money(transaction.amount, currencyCode),
                  style: pw.Theme.of(context).header1.copyWith(fontSize: 30),
                ),
              ),
              pw.Center(
                child: pw.Text(
                  transaction.isCredit ? 'Credit' : 'Debit',
                  style: pw.Theme.of(context).header3,
                ),
              ),
              pw.SizedBox(height: 16),
              _row('UTR / Reference', transaction.utrId, bold: true),
              _row('Date', _date(transaction.timestamp)),
              _row('From', fromLabel),
              _row('To', toLabel),
              _row('Method', transaction.paymentMethod),
              _row('Category', transaction.category),
              _row('Status', transaction.status),
              if (transaction.note.isNotEmpty) _row('Note', transaction.note),
              pw.SizedBox(height: 16),
              _divider(),
              pw.SizedBox(height: 8),
              pw.Text(
                'Generated locally by $appName. This is a simulator receipt — no real money moved.',
                style: pw.Theme.of(context).footer,
              ),
            ],
          );
        },
      ),
    );
    return doc.save();
  }

  /// Card statement PDF (last N transactions for a card).
  static Future<Uint8List> buildStatementPdf({
    required String appName,
    required VirtualCard card,
    required List<BankTransaction> transactions,
    required String currencyCode,
  }) async {
    final doc = pw.Document();
    doc.addPage(
      pw.Page(
        build: (context) {
          final rows = transactions.map((tx) {
            return pw.TableRow(
              children: [
                pw.Text(_date(tx.timestamp)),
                pw.Text(tx.title),
                pw.Text(tx.category),
                pw.Align(
                  alignment: pw.Alignment.centerRight,
                  child: pw.Text(
                    '${tx.isCredit ? '+' : '-'}${_money(tx.amount, currencyCode)}',
                  ),
                ),
              ],
            );
          }).toList();

          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              _header(appName, 'Card Statement'),
              pw.SizedBox(height: 12),
              _row('Holder', card.holderName),
              _row('Card', card.groupedNumber),
              _row('Network', card.network.label),
              _row('Type', card.cardType.label),
              _row('Expiry', card.expiry),
              pw.SizedBox(height: 12),
              _divider(),
              pw.SizedBox(height: 8),
              pw.Table(
                columnWidths: const {
                  0: pw.FlexColumnWidth(1.2),
                  1: pw.FlexColumnWidth(2.4),
                  2: pw.FlexColumnWidth(1.6),
                  3: pw.FlexColumnWidth(1.4),
                },
                children: [
                  pw.TableRow(
                    decoration: pw.BoxDecoration(
                      border: pw.Border(bottom: pw.BorderSide(color: PdfColors.grey400)),
                    ),
                    children: [
                      pw.Text('Date', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                      pw.Text('Description', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                      pw.Text('Category', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                      pw.Align(
                        alignment: pw.Alignment.centerRight,
                        child: pw.Text('Amount', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                      ),
                    ],
                  ),
                  ...rows,
                ],
              ),
              pw.SizedBox(height: 12),
              pw.Text(
                'Generated locally by $appName. Simulator statement only.',
                style: pw.Theme.of(context).footer,
              ),
            ],
          );
        },
      ),
    );
    return doc.save();
  }

  /// Invoice PDF.
  static Future<Uint8List> buildInvoicePdf({
    required String appName,
    required InvoiceItem invoice,
    required String currencyCode,
  }) async {
    final doc = pw.Document();
    doc.addPage(
      pw.Page(
        build: (context) {
          final itemRows = invoice.lineItems.map((item) {
            return pw.TableRow(
              children: [
                pw.Text(item.description),
                pw.Text(item.quantity.toStringAsFixed(0)),
                pw.Text(_money(item.unitPrice, currencyCode)),
                pw.Align(
                  alignment: pw.Alignment.centerRight,
                  child: pw.Text(_money(item.amount, currencyCode)),
                ),
              ],
            );
          }).toList();

          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              _header(appName, 'Invoice ${invoice.invoiceCode}'),
              pw.SizedBox(height: 12),
              _row('Issued', _date(invoice.issuedDate)),
              _row('Due', _date(invoice.dueDate)),
              _row('From', invoice.fromName),
              _row('For', invoice.forName),
              _row('Status', invoice.status.label),
              pw.SizedBox(height: 12),
              _divider(),
              pw.SizedBox(height: 8),
              pw.Table(
                columnWidths: const {
                  0: pw.FlexColumnWidth(2.6),
                  1: pw.FlexColumnWidth(0.9),
                  2: pw.FlexColumnWidth(1.3),
                  3: pw.FlexColumnWidth(1.3),
                },
                children: [
                  pw.TableRow(
                    decoration: pw.BoxDecoration(
                      border: pw.Border(bottom: pw.BorderSide(color: PdfColors.grey400)),
                    ),
                    children: [
                      pw.Text('Description', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                      pw.Text('Qty', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                      pw.Text('Unit', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                      pw.Align(
                        alignment: pw.Alignment.centerRight,
                        child: pw.Text('Amount', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                      ),
                    ],
                  ),
                  ...itemRows,
                ],
              ),
              pw.SizedBox(height: 12),
              _row('Subtotal', _money(invoice.subtotal, currencyCode)),
              _row('Tax (${invoice.taxPercent.toStringAsFixed(0)}%)', _money(invoice.taxAmount, currencyCode)),
              _row('Total', _money(invoice.totalAmount, currencyCode), bold: true),
              pw.SizedBox(height: 12),
              pw.Text(
                'Generated locally by $appName. Simulator invoice only.',
                style: pw.Theme.of(context).footer,
              ),
            ],
          );
        },
      ),
    );
    return doc.save();
  }
}
