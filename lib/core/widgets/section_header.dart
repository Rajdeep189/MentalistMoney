import 'package:flutter/material.dart';

import '../theme/app_themes.dart';
import '../utils/haptics.dart';

/// Section title with an optional trailing action ("View All ›").
class SectionHeader extends StatelessWidget {
  final String title;
  final VaultaTheme theme;
  final String? actionLabel;
  final VoidCallback? onAction;

  const SectionHeader({
    super.key,
    required this.title,
    required this.theme,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: theme.ink,
              letterSpacing: -0.3,
            ),
          ),
        ),
        if (actionLabel != null)
          GestureDetector(
            onTap: () {
              Haptics.selection();
              onAction?.call();
            },
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  actionLabel!,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: theme.accent,
                  ),
                ),
                const SizedBox(width: 2),
                Icon(Icons.chevron_right, size: 16, color: theme.accent),
              ],
            ),
          ),
      ],
    );
  }
}
