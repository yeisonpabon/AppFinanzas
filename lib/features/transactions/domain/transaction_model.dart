import 'package:flutter/material.dart';

class Transaction {
  final String id;
  final String title;
  final String date;
  final double amount;
  final bool isExpense;
  final IconData icon;

  Transaction({
    required this.id,
    required this.title,
    required this.date,
    required this.amount,
    required this.isExpense,
    required this.icon,
  });
}
