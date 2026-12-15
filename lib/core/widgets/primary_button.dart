import 'package:flutter/material.dart';

import '../theme/app_themes.dart';
import '../utils/haptics.dart';

/// The Vaulta primary pill CTA (matte black in light, accent in dark).
class PrimaryButton extends StatelessWidget {
  final String label;
  final VaultaTheme theme;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool loading;
  final bool expand;

  const PrimaryButton({
    super.key,
    required this.label,
    required this.theme,
    this.onPressed,
    this.icon,
    this.loading = false,
    this.expand = true,
  });

  @override
  Widget build(BuildContext context) {
    final button = SizedBox(
      height: 54,
      child: FilledButton(
        onPressed: loading
            ? null
            : () {
                Haptics.light();
                onPressed?.call();
              },
        style: FilledButton.styleFrom(
          backgroundColor: theme.cta,
          foregroundColor: theme.onCta,
          disabledBackgroundColor: theme.cta.withValues(alpha: 0.5),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
        ),
        child: loading
            ? SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: theme.onCta,
                ),
              )
            : Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (icon != null) ...[
                    Icon(icon, size: 19),
                    const SizedBox(width: 8),
                  ],
                  Text(label),
                ],
              ),
      ),
    );

    return expand ? SizedBox(width: double.infinity, child: button) : button;
  }
}
