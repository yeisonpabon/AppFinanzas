import 'package:flutter/material.dart';

class BudgetCategory {
  final String id;
  final String title;
  final double spent;
  final double limit;
  final Color color;
  final IconData icon;

  BudgetCategory({
    required this.id,
    required this.title,
    required this.spent,
    required this.limit,
    required this.color,
    required this.icon,
  });

  double get percentage => spent / limit;
  double get remaining => limit - spent;
}
