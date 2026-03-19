import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/constants/category_icon_bank.dart';
import '../providers/budget_provider.dart';
import '../../../transactions/presentation/providers/category_provider.dart';
import '../../../budgets/presentation/widgets/new_budget_sheet.dart';
import '../../../analysis/presentation/pages/analysis_page.dart';
import '../../../profile/presentation/pages/profile_page.dart';
import '../../../home/presentation/pages/home_page.dart';

class BudgetsPage extends ConsumerWidget {
  const BudgetsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = DateTime.now();
    final month = now.month;
    final year = now.year;

    final budgetsAsync = ref.watch(budgetsProvider((month: month, year: year)));

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Presupuestos',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textBody,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _getMonthName(month) + ' $year',
                    style: const TextStyle(
                      fontSize: 14,
                      color: AppColors.textSubtitle,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 32),

              // Main Budget Card
              _buildMainBudgetCard(ref, budgetsAsync),
              const SizedBox(height: 32),

              // Categories Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  const Text(
                    'Tus Categorías',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textBody,
                    ),
                  ),
                  GestureDetector(
                    child: const Text(
                      'Ver todo',
                      style: TextStyle(
                        fontSize: 14,
                        color: AppColors.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Budgets List
              budgetsAsync.when(
                data: (budgets) {
                  if (budgets.isEmpty) {
                    return Container(
                      padding: const EdgeInsets.all(32),
                      alignment: Alignment.center,
                      child: const Text(
                        'No hay presupuestos para este mes',
                        style: TextStyle(color: AppColors.textSubtitle),
                      ),
                    );
                  }
                  return Column(
                    children: budgets
                        .map((budget) => GestureDetector(
                              onTap: () => _openBudgetDetail(context, ref, budget),
                              child: _BudgetCardWidget(budget: budget),
                            ))
                        .toList(),
                  );
                },
                loading: () => const Center(
                  child: CircularProgressIndicator(color: AppColors.primary),
                ),
                error: (err, _) => Text(
                  'Error: $err',
                  style: const TextStyle(color: Colors.redAccent),
                ),
              ),

              const SizedBox(height: 16),

              // Add New Budget Button
              OutlinedButton(
                onPressed: () {
                  showModalBottomSheet(
                    context: context,
                    isScrollControlled: true,
                    backgroundColor: Colors.transparent,
                    builder: (context) => const NewBudgetSheet(),
                  );
                },
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  side: const BorderSide(color: AppColors.primary, width: 2),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(LucideIcons.plus, color: AppColors.primary),
                    SizedBox(width: 8),
                    Text(
                      'Nuevo Presupuesto',
                      style: TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 80),
            ],
          ),
        ),
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.only(top: 12, bottom: 24),
        decoration: BoxDecoration(
          color: AppColors.surface,
          border: const Border(
            top: BorderSide(color: AppColors.inputBorder, width: 1),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            _buildNavItem(
              context,
              LucideIcons.home,
              'Inicio',
              false,
              const HomePage(),
            ),
            _buildNavItem(
              context,
              LucideIcons.pieChart,
              'Presupuestos',
              true,
              null,
            ),
            const AnimatedFab(),
            _buildNavItem(
              context,
              LucideIcons.barChart2,
              'Análisis',
              false,
              const AnalysisPage(),
            ),
            _buildNavItem(
              context,
              LucideIcons.user,
              'Perfil',
              false,
              const ProfilePage(),
            ),
          ],
        ),
      ),
    );
  }

  void _openBudgetDetail(BuildContext context, WidgetRef ref, Budget budget) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _BudgetDetailSheet(budget: budget),
    );
  }

  Widget _buildMainBudgetCard(
    WidgetRef ref,
    AsyncValue<List<Budget>> budgetsAsync,
  ) {
    double totalBudgeted = 0;
    double totalSpent = 0;

    final now = DateTime.now();
    final spentAsync = ref.watch(totalBudgetSpentProvider((month: now.month, year: now.year)));

    if (budgetsAsync is AsyncData<List<Budget>>) {
      totalBudgeted = budgetsAsync.value.fold(
        0.0,
        (sum, b) => sum + b.limitAmount,
      );
    }

    if (spentAsync is AsyncData<double>) {
      totalSpent = spentAsync.value;
    }

    double totalPercentage = totalBudgeted > 0
        ? (totalSpent / totalBudgeted).clamp(0.0, 1.0)
        : 0;

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(32),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'GASTO EN PG.',
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textSubtitle,
                    letterSpacing: 1,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '\$${totalSpent.toStringAsFixed(0)}',
                  style: const TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textBody,
                  ),
                ),
                const SizedBox(height: 8),
                RichText(
                  text: TextSpan(
                    style: const TextStyle(fontFamily: 'Inter', fontSize: 13),
                    children: [
                      TextSpan(
                        text: '\$${totalBudgeted.toStringAsFixed(0)} ',
                        style: const TextStyle(
                          color: AppColors.primary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const TextSpan(
                        text: 'presupuestado',
                        style: TextStyle(color: AppColors.textSubtitle),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          // Circular Progress Area
          SizedBox(
            height: 100,
            width: 100,
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: 100,
                  height: 100,
                  child: CircularProgressIndicator(
                    value: totalPercentage,
                    strokeWidth: 8,
                    backgroundColor: const Color(0xFF2C1E3A),
                    valueColor: const AlwaysStoppedAnimation<Color>(
                      AppColors.primary,
                    ),
                  ),
                ),
                Text(
                  '${(totalPercentage * 100).toInt()}%',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textBody,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _getMonthName(int month) {
    const months = [
      'Enero',
      'Febrero',
      'Marzo',
      'Abril',
      'Mayo',
      'Junio',
      'Julio',
      'Agosto',
      'Septiembre',
      'Octubre',
      'Noviembre',
      'Diciembre',
    ];
    if (month >= 1 && month <= 12) return months[month - 1];
    return '';
  }

  Widget _buildNavItem(
    BuildContext context,
    IconData icon,
    String label,
    bool isActive,
    Widget? destination,
  ) {
    final color = isActive ? AppColors.primary : AppColors.textSubtitle;
    return GestureDetector(
      onTap: () {
        if (!isActive && destination != null) {
          Navigator.pushReplacement(
            context,
            PageRouteBuilder(
              pageBuilder: (context, a1, a2) => destination,
              transitionDuration: Duration.zero,
              reverseTransitionDuration: Duration.zero,
            ),
          );
        }
      },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 10,
              fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }
}

class _BudgetCardWidget extends ConsumerWidget {
  final Budget budget;

  const _BudgetCardWidget({required this.budget});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final spentAsync = ref.watch(
      categorySpentProvider((
        categoryId: budget.categoryId ?? '',
        month: budget.month,
        year: budget.year,
      )),
    );

    final groupAsync = ref.watch(
      categoryGroupFromCategoryProvider(budget.categoryId ?? ''),
    );

    return spentAsync.when(
      data: (spent) => _buildCard(budget, spent, groupAsync: groupAsync),
      loading: () => _buildCard(budget, 0, isLoading: true, groupAsync: groupAsync),
      error: (_, __) => _buildCard(budget, 0, isError: true, groupAsync: groupAsync),
    );
  }

  Widget _buildCard(
    Budget budget,
    double spent, {
    bool isLoading = false,
    bool isError = false,
    required AsyncValue<CategoryGroup?> groupAsync,
  }) {
    final double limit = budget.limitAmount;
    final double remaining = limit - spent;
    final bool isExceeded = spent > limit;
    final double percentage = limit > 0 ? (spent / limit) : 0;
    final double safePercentage = percentage > 1.0 ? 1.0 : percentage;

    final group = groupAsync.value;
    final color = group != null ? hexToColor(group.colorHex) : AppColors.primary;
    final icon = group != null ? getIconData(group.iconName) : LucideIcons.tag;
    final name = group != null ? group.name : 'Presupuesto';

    Color cardBorderColor = Colors.transparent;
    if (isExceeded) {
      cardBorderColor = color.withAlpha(50);
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: isExceeded ? cardBorderColor : AppColors.inputBorder,
          width: isExceeded ? 1 : 0,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: color.withAlpha(isExceeded ? 50 : 25),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      name,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: AppColors.textBody,
                      ),
                    ),
                    if (isLoading || groupAsync.isLoading)
                      const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    else
                      RichText(
                        text: TextSpan(
                          style: const TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 13,
                          ),
                          children: [
                            TextSpan(
                              text: isExceeded
                                  ? 'Excedido por: '
                                  : (remaining < limit * 0.2
                                        ? 'Crítico: '
                                        : 'Disponible: '),
                              style: TextStyle(
                                color: isExceeded
                                    ? color
                                    : (remaining < limit * 0.2
                                          ? color
                                          : AppColors.textSubtitle),
                              ),
                            ),
                            TextSpan(
                              text: isExceeded
                                  ? '\$${remaining.abs().toStringAsFixed(0)}'
                                  : '\$${remaining.toStringAsFixed(0)}${remaining < limit * 0.2 ? ' disp.' : ''}',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: isExceeded
                                    ? color
                                    : (remaining < limit * 0.2
                                          ? color
                                          : AppColors.textBody),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                Stack(
                  children: [
                    Container(
                      height: 8,
                      decoration: BoxDecoration(
                        color: AppColors.surfaceLight,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    FractionallySizedBox(
                      widthFactor: safePercentage,
                      child: Container(
                        height: 8,
                        decoration: BoxDecoration(
                          color: color,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${(percentage * 100).toInt()}% utilizado',
                      style: TextStyle(
                        fontSize: 12,
                        color: isExceeded ? color : AppColors.textSubtitle,
                      ),
                    ),
                    Text(
                      '\$${spent.toStringAsFixed(0)} / \$${limit.toStringAsFixed(0)}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSubtitle,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Budget Detail / Edit / Delete Bottom Sheet
// ---------------------------------------------------------------------------
class _BudgetDetailSheet extends ConsumerStatefulWidget {
  final Budget budget;
  const _BudgetDetailSheet({required this.budget});

  @override
  ConsumerState<_BudgetDetailSheet> createState() => _BudgetDetailSheetState();
}

class _BudgetDetailSheetState extends ConsumerState<_BudgetDetailSheet> {
  bool _isEditing = false;
  bool _isSaving = false;
  late final TextEditingController _limitController;

  @override
  void initState() {
    super.initState();
    _limitController = TextEditingController(
      text: widget.budget.limitAmount.toStringAsFixed(0),
    );
  }

  @override
  void dispose() {
    _limitController.dispose();
    super.dispose();
  }

  Future<void> _saveLimit() async {
    final newLimit = double.tryParse(_limitController.text.replaceAll(',', '.'));
    if (newLimit == null || newLimit <= 0) return;
    setState(() => _isSaving = true);
    await ref.read(budgetDaoProvider).updateBudgetLimit(widget.budget.id, newLimit);
    if (mounted) Navigator.pop(context);
  }

  Future<void> _deleteBudget() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('¿Eliminar presupuesto?', style: TextStyle(color: AppColors.textBody)),
        content: const Text(
          'Esta acción no se puede deshacer.',
          style: TextStyle(color: AppColors.textSubtitle),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar', style: TextStyle(color: AppColors.textSubtitle)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Eliminar', style: TextStyle(color: AppColors.primary)),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      await ref.read(budgetDaoProvider).deleteBudget(widget.budget.id);
      if (mounted) Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final groupAsync = ref.watch(
      categoryGroupFromCategoryProvider(widget.budget.categoryId ?? ''),
    );
    final group = groupAsync.value;
    final color = group != null ? hexToColor(group.colorHex) : AppColors.primary;
    final name = group?.name ?? 'Presupuesto';

    return Container(
      padding: EdgeInsets.only(
        top: 24,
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
              width: 48,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.inputBorder,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 24),

          // Title
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.15),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  group != null ? getIconData(group.iconName) : LucideIcons.tag,
                  color: color,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Text(
                name,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textBody,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),

          if (_isEditing) ...[
            // Edit Form
            Text(
              'NUEVO LÍMITE',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: AppColors.textSubtitle,
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  const Text(
                    '\$',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _limitController,
                      autofocus: true,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textBody,
                      ),
                      decoration: const InputDecoration(border: InputBorder.none),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => setState(() => _isEditing = false),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      side: const BorderSide(color: AppColors.inputBorder),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)),
                    ),
                    child: const Text('Cancelar',
                        style: TextStyle(color: AppColors.textSubtitle)),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: _isSaving ? null : _saveLimit,
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      backgroundColor: AppColors.primary,
                      foregroundColor: AppColors.background,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)),
                    ),
                    child: _isSaving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: AppColors.background))
                        : const Text('Guardar'),
                  ),
                ),
              ],
            ),
          ] else ...[
            // Action Buttons
            ElevatedButton.icon(
              onPressed: () => setState(() => _isEditing = true),
              icon: const Icon(LucideIcons.pencil, size: 18),
              label: Text(
                  'Editar Límite  (\$${widget.budget.limitAmount.toStringAsFixed(0)} actual)'),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.background,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _deleteBudget,
              icon: Icon(LucideIcons.trash2, size: 18, color: color),
              label: Text('Eliminar Presupuesto',
                  style: TextStyle(color: color)),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
                side: BorderSide(color: color.withOpacity(0.4)),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
