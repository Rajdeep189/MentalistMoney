import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:printing/printing.dart';

import '../../core/services/pdf_service.dart';
import '../../core/services/notification_service.dart';
import '../../core/theme/app_themes.dart';
import '../../core/theme/mesh_background.dart';
import '../../core/theme/theme_controller.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/haptics.dart';
import '../../core/utils/id_generator.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/primary_button.dart';
import '../../models/invoice_item.dart';
import '../../providers/invoices_provider.dart';
import '../../providers/settings_provider.dart';

/// Invoices: create, track pending/paid, export PDF, schedule reminders.
class InvoicesScreen extends ConsumerWidget {
  const InvoicesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = ref.watch(vaultaThemeProvider);
    final invoices = ref.watch(invoicesProvider);
    final currencyCode = ref.watch(settingsProvider).currencyCode;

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
                    _BackButton(theme: theme),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Text(
                        'Invoices',
                        style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: theme.ink, letterSpacing: -0.4),
                      ),
                    ),
                    GestureDetector(
                      onTap: () => _openCreateSheet(context, ref, theme),
                      child: Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: theme.card,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: theme.border),
                        ),
                        child: Icon(Icons.add_rounded, color: theme.ink, size: 24),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                if (invoices.isEmpty)
                  EmptyState(
                    icon: Icons.receipt_long_rounded,
                    title: 'No invoices yet',
                    subtitle: 'Create invoices with line items, tax and due dates — then export them as PDFs.',
                    theme: theme,
                    actionLabel: 'Create invoice',
                    onAction: () => _openCreateSheet(context, ref, theme),
                  )
                else
                  for (final invoice in invoices)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: _InvoiceCard(
                        theme: theme,
                        invoice: invoice,
                        currencyCode: currencyCode,
                        onTogglePaid: () async {
                          Haptics.light();
                          final next = invoice.status == InvoiceStatus.pending
                              ? InvoiceStatus.paid
                              : InvoiceStatus.pending;
                          await ref
                              .read(invoicesProvider.notifier)
                              .update(invoice.copyWith(status: next));
                        },
                        onExport: () async {
                          Haptics.light();
                          final bytes = await PdfService.buildInvoicePdf(
                            appName: ref.read(settingsProvider).appName,
                            invoice: invoice,
                            currencyCode: currencyCode,
                          );
                          await Printing.sharePdf(
                            bytes: bytes,
                            filename: '${invoice.invoiceCode}.pdf',
                          );
                        },
                        onRemind: () async {
                          Haptics.light();
                          await NotificationService.instance
                              .scheduleInvoiceReminder(invoice);
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Reminder scheduled.')),
                            );
                          }
                        },
                        onDelete: () {
                          Haptics.light();
                          ref.read(invoicesProvider.notifier).remove(invoice.id!);
                        },
                      ),
                    ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _openCreateSheet(BuildContext context, WidgetRef ref, VaultaTheme theme) {
    final fromController = TextEditingController(text: ref.read(settingsProvider).userName);
    final forController = TextEditingController();
    final descController = TextEditingController();
    final rateController = TextEditingController();
    final taxController = TextEditingController(text: '18');

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.only(
            left: 24,
            right: 24,
            top: 20,
            bottom: MediaQuery.of(context).viewInsets.bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('New invoice', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: theme.ink)),
              const SizedBox(height: 16),
              TextField(
                controller: fromController,
                decoration: const InputDecoration(labelText: 'From', prefixIcon: Icon(Icons.business_rounded)),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: forController,
                decoration: const InputDecoration(labelText: 'For (client)', prefixIcon: Icon(Icons.person_rounded)),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: descController,
                decoration: const InputDecoration(labelText: 'Line item description', prefixIcon: Icon(Icons.description_rounded)),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: rateController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Amount', prefixIcon: Icon(Icons.payments_rounded)),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: taxController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Tax %', prefixIcon: Icon(Icons.percent_rounded)),
              ),
              const SizedBox(height: 20),
              PrimaryButton(
                label: 'Create invoice',
                theme: theme,
                onPressed: () async {
                  final rate = CurrencyFormatter.parse(rateController.text) ?? 0;
                  final tax = double.tryParse(taxController.text.trim()) ?? 0;
                  if (forController.text.trim().isEmpty || rate <= 0) return;

                  await ref.read(invoicesProvider.notifier).add(
                        InvoiceItem(
                          invoiceCode: IdGenerator.invoiceCode(),
                          issuedDate: DateTime.now(),
                          dueDate: DateTime.now().add(const Duration(days: 14)),
                          autoReminderNote: 'Reminder 2 days before due date',
                          fromName: fromController.text.trim().isEmpty
                              ? 'Vaulta Member'
                              : fromController.text.trim(),
                          forName: forController.text.trim(),
                          lineItems: [
                            InvoiceLineItem(
                              description: descController.text.trim().isEmpty
                                  ? 'Service'
                                  : descController.text.trim(),
                              quantity: 1,
                              unitPrice: rate,
                            ),
                          ],
                          taxPercent: tax,
                          totalAmount: rate * (1 + tax / 100),
                          status: InvoiceStatus.pending,
                        ),
                      );
                  await Haptics.success();
                  if (sheetContext.mounted) Navigator.of(sheetContext).pop();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InvoiceCard extends StatelessWidget {
  final VaultaTheme theme;
  final InvoiceItem invoice;
  final String currencyCode;
  final VoidCallback onTogglePaid;
  final VoidCallback onExport;
  final VoidCallback onRemind;
  final VoidCallback onDelete;

  const _InvoiceCard({
    required this.theme,
    required this.invoice,
    required this.currencyCode,
    required this.onTogglePaid,
    required this.onExport,
    required this.onRemind,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final isPending = invoice.status == InvoiceStatus.pending;
    final due = DateFormat('dd MMM yyyy').format(invoice.dueDate);

    return GlassCard(
      theme: theme,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      invoice.invoiceCode,
                      style: GoogleFonts.jetBrainsMono(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: theme.accent,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${invoice.fromName} → ${invoice.forName}',
                      style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: theme.ink),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: isPending ? theme.warningBg : theme.successBg,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  invoice.status.label,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    color: isPending ? theme.warning : theme.success,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Total', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: theme.inkMuted)),
                    const SizedBox(height: 2),
                    StyledAmountText(
                      amount: invoice.totalAmount,
                      currencyCode: currencyCode,
                      style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900, color: theme.ink),
                      decimalScale: 0.62,
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Due date', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: theme.inkMuted)),
                    const SizedBox(height: 2),
                    Text(
                      due,
                      style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: theme.ink),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Tax', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: theme.inkMuted)),
                    const SizedBox(height: 2),
                    Text(
                      '${invoice.taxPercent.toStringAsFixed(0)}%',
                      style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: theme.ink),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            invoice.autoReminderNote,
            style: TextStyle(fontSize: 11, color: theme.inkMuted, fontWeight: FontWeight.w500),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: onTogglePaid,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 42),
                    side: BorderSide(color: theme.border),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                  ),
                  child: Text(isPending ? 'Mark paid' : 'Mark pending'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton(
                  onPressed: onExport,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 42),
                    side: BorderSide(color: theme.border),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                  ),
                  child: const Text('Export PDF'),
                ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: onRemind,
                child: Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: theme.accent.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Icon(Icons.notifications_active_rounded, color: theme.accent, size: 19),
                ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: onDelete,
                child: Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: theme.danger.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Icon(Icons.delete_outline_rounded, color: theme.danger, size: 19),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _BackButton extends StatelessWidget {
  final VaultaTheme theme;

  const _BackButton({required this.theme});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        if (context.canPop()) {
          context.pop();
        } else {
          context.go('/more');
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
        child: Icon(Icons.arrow_back_rounded, color: theme.ink, size: 22),
      ),
    );
  }
}
