import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/constants/category_icon_bank.dart';
import '../../domain/models/transaction_with_category.dart';
import '../providers/transaction_provider.dart';
import '../widgets/transaction_detail_sheet.dart';

class TransactionHistoryPage extends ConsumerStatefulWidget {
  const TransactionHistoryPage({super.key});

  @override
  ConsumerState<TransactionHistoryPage> createState() =>
      _TransactionHistoryPageState();
}

class _TransactionHistoryPageState
    extends ConsumerState<TransactionHistoryPage> {
  int _selectedMonth = DateTime.now().month;
  int _selectedYear = DateTime.now().year;

  void _changeMonth(int delta) {
    setState(() {
      final dt = DateTime(_selectedYear, _selectedMonth + delta);
      _selectedMonth = dt.month;
      _selectedYear = dt.year;
    });
  }

  String _monthName(int m) {
    const names = [
      'Enero', 'Febrero', 'Marzo', 'Abril', 'Mayo', 'Junio',
      'Julio', 'Agosto', 'Septiembre', 'Octubre', 'Noviembre', 'Diciembre'
    ];
    return names[m - 1];
  }

  @override
  Widget build(BuildContext context) {
    final txAsync = ref.watch(
      monthlyTransactionsProvider(
          (month: _selectedMonth, year: _selectedYear)),
    );

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(LucideIcons.arrowLeft, color: AppColors.textBody),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Historial',
          style: TextStyle(
            color: AppColors.textBody,
            fontWeight: FontWeight.bold,
            fontSize: 20,
          ),
        ),
        centerTitle: false,
      ),
      body: Column(
        children: [
          // Month navigator
          Container(
            color: AppColors.surface,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  icon: const Icon(LucideIcons.chevronLeft,
                      color: AppColors.primary),
                  onPressed: () => _changeMonth(-1),
                ),
                Text(
                  '${_monthName(_selectedMonth)} $_selectedYear',
                  style: GoogleFonts.inter(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textBody,
                  ),
                ),
                IconButton(
                  icon: const Icon(LucideIcons.chevronRight,
                      color: AppColors.primary),
                  onPressed: () => _changeMonth(1),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: AppColors.inputBorder),

          // Transaction list
          Expanded(
            child: txAsync.when(
              data: (txList) {
                if (txList.isEmpty) {
                  return const Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(LucideIcons.inbox,
                            size: 48, color: AppColors.textSubtitle),
                        SizedBox(height: 12),
                        Text(
                          'Sin transacciones este mes',
                          style: TextStyle(color: AppColors.textSubtitle),
                        ),
                      ],
                    ),
                  );
                }

                // Sort by date desc
                final sorted = [...txList]
                  ..sort((a, b) =>
                      b.transaction.date.compareTo(a.transaction.date));

                // Group by date (day)
                final Map<String, List<TransactionWithCategory>> grouped = {};
                for (final tx in sorted) {
                  final key = _dateKey(tx.transaction.date);
                  grouped.putIfAbsent(key, () => []).add(tx);
                }

                return ListView.builder(
                  padding: const EdgeInsets.only(top: 8, bottom: 80),
                  itemCount: grouped.length,
                  itemBuilder: (context, i) {
                    final dateKey = grouped.keys.elementAt(i);
                    final dayTxs = grouped[dateKey]!;
                    final dayTotal = dayTxs.fold(0.0, (sum, tx) {
                      return sum +
                          (tx.transaction.isExpense == true
                              ? -tx.transaction.amount
                              : tx.transaction.amount);
                    });

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Date header
                        Padding(
                          padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                dateKey,
                                style: GoogleFonts.inter(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.textSubtitle,
                                  letterSpacing: 0.5,
                                ),
                              ),
                              Text(
                                '${dayTotal >= 0 ? '+' : ''}\$${dayTotal.toStringAsFixed(0)}',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: dayTotal >= 0
                                      ? AppColors.primary
                                      : AppColors.textSubtitle,
                                ),
                              ),
                            ],
                          ),
                        ),
                        ...dayTxs.map((tx) => _TransactionRow(tx: tx)),
                      ],
                    );
                  },
                );
              },
              loading: () =>
                  const Center(child: CircularProgressIndicator(color: AppColors.primary)),
              error: (e, _) => Center(
                child: Text('Error: $e',
                    style: const TextStyle(color: AppColors.textSubtitle)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _dateKey(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final txDay = DateTime(date.year, date.month, date.day);
    final diff = today.difference(txDay).inDays;

    if (diff == 0) return 'Hoy';
    if (diff == 1) return 'Ayer';

    const months = [
      'ene', 'feb', 'mar', 'abr', 'may', 'jun',
      'jul', 'ago', 'sep', 'oct', 'nov', 'dic'
    ];
    return '${date.day} ${months[date.month - 1]} ${date.year != now.year ? date.year : ""}';
  }
}

class _TransactionRow extends StatelessWidget {
  final TransactionWithCategory tx;
  const _TransactionRow({required this.tx});

  @override
  Widget build(BuildContext context) {
    final t = tx.transaction;
    final group = tx.group;
    final category = tx.category;
    final color = group != null ? hexToColor(group.colorHex) : AppColors.primary;
    final iconName = group?.iconName ?? 'tag';
    final timeStr =
        '${t.date.hour.toString().padLeft(2, '0')}:${t.date.minute.toString().padLeft(2, '0')}';

    return GestureDetector(
      onTap: () {
        showModalBottomSheet(
          context: context,
          isScrollControlled: true,
          backgroundColor: Colors.transparent,
          builder: (_) => TransactionDetailSheet(tx: tx),
        );
      },
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: color.withOpacity(0.15),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(getIconData(iconName), color: color, size: 20),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    group?.name ?? 'Transacción',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                      color: AppColors.textBody,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${category?.name ?? 'General'} • $timeStr',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSubtitle,
                    ),
                  ),
                ],
              ),
            ),
            Text(
              '${t.isExpense == true ? '-' : '+'}\$${t.amount.toStringAsFixed(0)}',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 15,
                color: t.isExpense == true ? AppColors.textBody : AppColors.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
