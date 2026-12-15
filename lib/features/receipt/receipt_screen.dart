import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:barcode_widget/barcode_widget.dart';
import 'package:printing/printing.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/services/pdf_service.dart';
import '../../core/theme/app_themes.dart';
import '../../core/theme/mesh_background.dart';
import '../../core/theme/theme_controller.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/haptics.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/primary_button.dart';
import '../../providers/settings_provider.dart';
import '../../providers/transactions_provider.dart';

/// Full-screen payment receipt: QR code, UTR in JetBrains Mono,
/// amount, parties, and PDF/share export.
class ReceiptScreen extends ConsumerWidget {
  final int transactionId;

  const ReceiptScreen({super.key, required this.transactionId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = ref.watch(vaultaThemeProvider);
    final currencyCode = ref.watch(settingsProvider).currencyCode;
    final transaction = ref.watch(transactionByIdProvider(transactionId));

    if (transaction == null) {
      return Scaffold(
        body: Stack(
          children: [
            MeshBackground(theme: theme),
            SafeArea(
              child: Center(
                child: Text(
                  'Transaction not found.',
                  style: TextStyle(color: theme.ink, fontSize: 16),
                ),
              ),
            ),
          ],
        ),
      );
    }

    final time = DateFormat('dd MMM yyyy, hh:mm a').format(transaction.timestamp);
    final qrData = 'VLTN|${transaction.utrId}|${transaction.amount.toStringAsFixed(2)}|${transaction.isCredit ? 'C' : 'D'}';

    return Scaffold(
      body: Stack(
        children: [
          MeshBackground(theme: theme),
          SafeArea(
            child: ListView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 40),
              children: [
                Row(
                  children: [
                    GestureDetector(
                      onTap: () {
                        if (context.canPop()) {
                          context.pop();
                        } else {
                          context.go('/home');
                        }
                      },
                      child: Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: theme.card,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: theme.border),
                        ),
                        child: Icon(Icons.close_rounded, color: theme.ink, size: 22),
                      ),
                    ),
                    const Spacer(),
                    Text(
                      'Receipt',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: theme.ink,
                      ),
                    ),
                    const Spacer(),
                    const SizedBox(width: 42),
                  ],
                ),
                const SizedBox(height: 24),

                // Status + amount
                Center(
                  child: Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: (transaction.isCredit ? theme.success : theme.accent).withValues(alpha: 0.15),
                    ),
                    child: Icon(
                      transaction.isCredit
                          ? Icons.arrow_downward_rounded
                          : Icons.arrow_upward_rounded,
                      color: transaction.isCredit ? theme.success : theme.accent,
                      size: 30,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Center(
                  child: Text(
                    transaction.isCredit ? 'Money received' : 'Payment sent',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: theme.inkMuted),
                  ),
                ),
                const SizedBox(height: 6),
                Center(
                  child: StyledAmountText(
                    amount: transaction.amount,
                    currencyCode: currencyCode,
                    style: TextStyle(
                      fontSize: 38,
                      fontWeight: FontWeight.w900,
                      color: theme.ink,
                      letterSpacing: -1,
                    ),
                    decimalScale: 0.6,
                  ),
                ),
                const SizedBox(height: 28),

                // QR code + UTR barcode
                GlassCard(
                  theme: theme,
                  child: Column(
                    children: [
                      QrImageView(
                        data: qrData,
                        size: 150,
                        backgroundColor: Colors.white,
                        padding: const EdgeInsets.all(10),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Scan to verify',
                        style: TextStyle(fontSize: 12, color: theme.inkMuted, fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 14),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: Container(
                          color: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          child: BarcodeWidget(
                            barcode: Barcode.code128(),
                            data: transaction.utrId,
                            width: double.infinity,
                            height: 52,
                            drawText: false,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Details
                GlassCard(
                  theme: theme,
                  child: Column(
                    children: [
                      _DetailRow(
                        label: 'UTR ID',
                        value: transaction.utrId,
                        theme: theme,
                        mono: true,
                      ),
                      Divider(color: theme.border),
                      _DetailRow(label: 'Title', value: transaction.title, theme: theme),
                      Divider(color: theme.border),
                      _DetailRow(label: 'Description', value: transaction.subtitle, theme: theme),
                      Divider(color: theme.border),
                      _DetailRow(label: 'Category', value: transaction.category, theme: theme),
                      Divider(color: theme.border),
                      _DetailRow(label: 'Method', value: transaction.paymentMethod, theme: theme),
                      Divider(color: theme.border),
                      _DetailRow(label: 'Status', value: transaction.status, theme: theme),
                      Divider(color: theme.border),
                      _DetailRow(label: 'Date & time', value: time, theme: theme),
                      if (transaction.note.isNotEmpty) ...[
                        Divider(color: theme.border),
                        _DetailRow(label: 'Note', value: transaction.note!, theme: theme),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                PrimaryButton(
                  label: 'Export PDF',
                  theme: theme,
                  icon: Icons.picture_as_pdf_rounded,
                  onPressed: () async {
                    Haptics.light();
                    final bytes = await PdfService.buildReceiptPdf(
                      appName: ref.read(settingsProvider).appName,
                      transaction: transaction,
                      currencyCode: currencyCode,
                      fromLabel: transaction.isCredit ? transaction.subtitle : transaction.title,
                      toLabel: transaction.isCredit ? transaction.title : transaction.subtitle,
                    );
                    await Printing.sharePdf(
                      bytes: bytes,
                      filename: 'receipt_${transaction.utrId}.pdf',
                    );
                  },
                ),
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed: () {
                    Haptics.light();
                    Share.share(
                      '${ref.read(settingsProvider).appName} receipt\n'
                      '${transaction.isCredit ? 'Received' : 'Sent'} '
                      '${CurrencyFormatter.format(transaction.amount, currencyCode)}\n'
                      '${transaction.title} — ${transaction.subtitle}\n'
                      'UTR: ${transaction.utrId}\n'
                      'Date: $time',
                    );
                  },
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(double.infinity, 52),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                    side: BorderSide(color: theme.border),
                  ),
                  child: const Text('Share receipt'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;
  final VaultaTheme theme;
  final bool mono;

  const _DetailRow({
    required this.label,
    required this.value,
    required this.theme,
    this.mono = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              label,
              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: theme.inkMuted),
            ),
          ),
          Expanded(
            child: mono
                ? Text(
                    value,
                    textAlign: TextAlign.right,
                    style: GoogleFonts.jetBrainsMono(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: theme.ink,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  )
                : Text(
                    value,
                    textAlign: TextAlign.right,
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: theme.ink),
                  ),
          ),
        ],
      ),
    );
  }
}
