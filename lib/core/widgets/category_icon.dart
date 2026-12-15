import 'package:flutter/material.dart';

import '../constants/app_categories.dart';

/// A rounded category glyph: tinted disc + icon, used in transaction rows.
class CategoryIcon extends StatelessWidget {
  final String category;
  final double size;

  const CategoryIcon({super.key, required this.category, this.size = 46});

  @override
  Widget build(BuildContext context) {
    final color = AppCategories.colorFor(category);
    final icon = AppCategories.iconFor(category);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(size * 0.32),
      ),
      child: Icon(icon, size: size * 0.52, color: color),
    );
  }
}
