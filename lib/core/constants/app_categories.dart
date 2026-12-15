import 'package:flutter/material.dart';

/// A spending/income category with its icon + brand color.
class AppCategory {
  final String name;
  final IconData icon;
  final Color color;

  const AppCategory({required this.name, required this.icon, required this.color});
}

/// The fixed category taxonomy used by transactions, insights and charts.
class AppCategories {
  static const List<AppCategory> all = [
    AppCategory(name: 'Food & Dining', icon: Icons.restaurant, color: Color(0xFFF59E0B)),
    AppCategory(name: 'Groceries', icon: Icons.shopping_basket, color: Color(0xFF22C55E)),
    AppCategory(name: 'Transport', icon: Icons.directions_car, color: Color(0xFF3B82F6)),
    AppCategory(name: 'Transfer', icon: Icons.swap_horiz, color: Color(0xFF8B5CF6)),
    AppCategory(name: 'Entertainment', icon: Icons.movie, color: Color(0xFFEC4899)),
    AppCategory(name: 'Shopping', icon: Icons.shopping_bag, color: Color(0xFF06B6D4)),
    AppCategory(name: 'Bills & Utilities', icon: Icons.receipt_long, color: Color(0xFF64748B)),
    AppCategory(name: 'Health', icon: Icons.favorite, color: Color(0xFFEF4444)),
    AppCategory(name: 'Debt', icon: Icons.account_balance, color: Color(0xFFF97316)),
    AppCategory(name: 'Education', icon: Icons.school, color: Color(0xFF6366F1)),
    AppCategory(name: 'Income', icon: Icons.payments, color: Color(0xFF10B981)),
    AppCategory(name: 'Investment', icon: Icons.trending_up, color: Color(0xFF14B8A6)),
    AppCategory(name: 'Other', icon: Icons.category, color: Color(0xFF94A3B8)),
  ];

  static AppCategory byName(String name) {
    for (final category in all) {
      if (category.name == name) return category;
    }
    return all.last;
  }

  static Color colorFor(String name) => byName(name).color;

  static IconData iconFor(String name) => byName(name).icon;
}
