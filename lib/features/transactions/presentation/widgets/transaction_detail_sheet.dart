import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/constants/category_icon_bank.dart';
import '../../../../core/providers/database_provider.dart';
import '../../domain/models/transaction_with_category.dart';
import 'new_transaction_sheet.dart';

// ---------------------------------------------------------------------------
// Transaction Detail Bottom Sheet — reusable from home & history
// ---------------------------------------------------------------------------
class TransactionDetailSheet extends ConsumerStatefulWidget {
  final TransactionWithCategory tx;

  const TransactionDetailSheet({super.key, required this.tx});

  @override
  ConsumerState<TransactionDetailSheet> createState() =>
      _TransactionDetailSheetState();
}

class _TransactionDetailSheetState
    extends ConsumerState<TransactionDetailSheet> {
  bool _isDeleting = false;

  Future<void> _delete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('¿Eliminar transacción?',
            style: TextStyle(color: AppColors.textBody)),
        content: const Text('Esta acción no se puede deshacer.',
            style: TextStyle(color: AppColors.textSubtitle)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar',
                style: TextStyle(color: AppColors.textSubtitle)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Eliminar',
                style: TextStyle(color: AppColors.primary)),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      setState(() => _isDeleting = true);
      await ref
          .read(databaseProvider)
          .transactionDao
          .deleteTransaction(widget.tx.transaction.id);
      if (mounted) Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tx = widget.tx.transaction;
    final group = widget.tx.group;
    final category = widget.tx.category;

    final color =
        group != null ? hexToColor(group.colorHex) : AppColors.primary;
    final iconName = group?.iconName ?? 'tag';
    final groupName = group?.name ?? 'Transacción';
    final catName = category?.name ?? 'General';
    final isExpense = tx.isExpense;

    final date = tx.date;
    final dateStr =
        '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
    final timeStr =
        '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';

    return Container(
      padding: EdgeInsets.only(
        top: 8,
        left: 24,
        right: 24,
        bottom: MediaQuery.of(context).viewInsets.bottom + 32,
      ),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Handle
          Center(
            child: Container(
              margin: const EdgeInsets.only(top: 12, bottom: 20),
              width: 48,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.inputBorder,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),

          // Icon + Amount hero
          Center(
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.15),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(getIconData(iconName), color: color, size: 32),
                ),
                const SizedBox(height: 16),
                Text(
                  '${isExpense == true ? '-' : '+'}\$${tx.amount.toStringAsFixed(2)}',
                  style: TextStyle(
                    fontSize: 36,
                    fontWeight: FontWeight.bold,
                    color: isExpense == true ? AppColors.textBody : AppColors.primary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),

          // Info rows
          _InfoRow(icon: LucideIcons.tag, label: 'Grupo', value: groupName),
          _InfoRow(icon: LucideIcons.layers, label: 'Subcategoría', value: catName),
          _InfoRow(icon: LucideIcons.calendar, label: 'Fecha', value: dateStr),
          _InfoRow(icon: LucideIcons.clock, label: 'Hora', value: timeStr),
          if (tx.note != null && tx.note!.isNotEmpty)
            _InfoRow(icon: LucideIcons.alignLeft, label: 'Nota', value: tx.note!),
          const SizedBox(height: 24),

          // Action buttons
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _isDeleting ? null : _delete,
                  icon: const Icon(LucideIcons.trash2, size: 16),
                  label: const Text('Eliminar'),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    foregroundColor: color,
                    side: BorderSide(color: color.withOpacity(0.4)),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.pop(context); // Close detail sheet
                    showModalBottomSheet(
                      context: context,
                      isScrollControlled: true,
                      backgroundColor: Colors.transparent,
                      builder: (context) => NewTransactionSheet(
                        transactionToEdit: widget.tx,
                      ),
                    );
                  },
                  icon: const Icon(LucideIcons.pencil, size: 16),
                  label: const Text('Editar'),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    backgroundColor: AppColors.primary,
                    foregroundColor: AppColors.background,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _InfoRow(
      {required this.icon, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: AppColors.textSubtitle),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSubtitle,
                    letterSpacing: 0.8,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 15,
                    color: AppColors.textBody,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
