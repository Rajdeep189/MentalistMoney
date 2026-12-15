import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_themes.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/widgets/category_icon.dart';
import '../../../models/bank_transaction.dart';

/// One row in a transaction feed: category glyph, title, time, signed amount.
class TransactionTile extends StatelessWidget {
  final BankTransaction transaction;
  final VaultaTheme theme;
  final String currencyCode;
  final VoidCallback? onTap;

  const TransactionTile({
    super.key,
    required this.transaction,
    required this.theme,
    required this.currencyCode,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final time = DateFormat('hh:mm a').format(transaction.timestamp);
    final date = DateFormat('dd MMM').format(transaction.timestamp);
    final amountColor = transaction.isCredit ? theme.success : theme.ink;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          children: [
            CategoryIcon(category: transaction.category),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    transaction.title,
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      color: theme.ink,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '$date · $time · ${transaction.paymentMethod}',
                    style: TextStyle(fontSize: 11.5, color: theme.inkMuted, fontWeight: FontWeight.w500),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Text(
              CurrencyFormatter.formatSigned(transaction.signedAmount, currencyCode),
              style: TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w800,
                color: amountColor,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
