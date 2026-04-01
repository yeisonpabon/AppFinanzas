import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/database/app_database.dart';
import '../../../../features/auth/presentation/providers/auth_provider.dart';
import '../../../../features/budgets/presentation/providers/budget_provider.dart';
import '../../../transactions/presentation/providers/category_provider.dart';
import '../../../../core/constants/category_icon_bank.dart';
import 'package:app_finanzas/core/providers/database_provider.dart';
import '../../../../features/transactions/presentation/widgets/new_category_sheet.dart';
import 'package:app_finanzas/core/services/sync_service.dart';
import 'package:drift/drift.dart' as drift;

class NewBudgetSheet extends ConsumerStatefulWidget {
  const NewBudgetSheet({super.key});

  @override
  ConsumerState<NewBudgetSheet> createState() => _NewBudgetSheetState();
}

class _NewBudgetSheetState extends ConsumerState<NewBudgetSheet> {
  String? _selectedGroupId;
  final TextEditingController _amountController = TextEditingController();
  bool _isSaving = false;
  bool _showSuccess = false;
  bool _isExpense = true;
  bool _seeded = false;

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  /// Seeds default hierarchical categories into the DB if the user has none yet.
  Future<void> _seedIfEmpty(String userId) async {
    if (_seeded) return;
    _seeded = true;

    final dao = ref.read(databaseProvider).categoryDao;
    final count = await dao.countUserGroups(userId);
    if (count == 0) {
      for (final group in kDefaultHierarchicalCategories) {
        final groupSlug = group.name.toLowerCase().replaceAll(' ', '_');
        final finalGroupId = '${userId}_$groupSlug';

        await dao.insertGroup(
          CategoryGroupsCompanion.insert(
            id: finalGroupId,
            userId: userId,
            name: group.name,
            type: group.type,
            iconName: drift.Value(group.iconName),
            colorHex: drift.Value(group.colorHex),
          ),
        );

        for (final subName in group.subcats) {
          final subSlug = subName.toLowerCase().replaceAll(' ', '_');
          await dao.insertSubcategory(
            CategoriesCompanion.insert(
              id: '${finalGroupId}_$subSlug',
              groupId: finalGroupId,
              name: subName,
            ),
          );
        }
      }
      
      // Trigger background sync if we seeded
      ref.read(syncServiceProvider).pushLocalChanges(userId);
    }
  }

  Future<void> _saveBudget() async {
    final amountText = _amountController.text.replaceAll(',', '.');
    final limitAmount = double.tryParse(amountText);

    if (limitAmount == null || limitAmount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Por favor, ingresa un monto válido')),
      );
      return;
    }

    if (_selectedGroupId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Por favor, selecciona una categoría')),
      );
      return;
    }

    final authState = ref.read(authProvider);
    if (authState.user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Debe iniciar sesión para guardar')),
      );
      return;
    }

    setState(() => _isSaving = true);

    final dao = ref.read(budgetDaoProvider);
    final categoryDao = ref.read(databaseProvider).categoryDao;

    try {
      // Resolve to general category for the selected group
      final generalCat = await categoryDao.getOrCreateGeneralCategory(
        _selectedGroupId!,
        authState.user!.id,
      );
      final String finalCategoryId = generalCat.id;

      final now = DateTime.now();
      await dao.insertBudget(
        BudgetsCompanion.insert(
          userId: authState.user!.id,
          categoryId: drift.Value(finalCategoryId),
          limitAmount: limitAmount,
          month: now.month,
          year: now.year,
        ),
      ).timeout(const Duration(seconds: 4));

      // Trigger background sync
      ref.read(syncServiceProvider).pushLocalChanges(authState.user!.id);

      if (mounted) {
        setState(() {
          _isSaving = false;
          _showSuccess = true;
        });

        await Future.delayed(const Duration(milliseconds: 1500));

        if (mounted && Navigator.canPop(context)) {
          Navigator.pop(context);
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSaving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al guardar: Base de datos no disponible ($e)'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    }
  }

  Widget _buildSuccessAnimation() {
    return Container(
      height: 250,
      alignment: Alignment.center,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(LucideIcons.checkCircle, color: AppColors.primary, size: 80),
          const SizedBox(height: 16),
          Text(
            '¡Presupuesto Creado!',
            style: GoogleFonts.inter(
              color: AppColors.textBody,
              fontWeight: FontWeight.bold,
              fontSize: 24,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_showSuccess) {
      return _buildSuccessAnimation();
    }

    final authState = ref.watch(authProvider);
    final userId = authState.user?.id ?? '';

    if (userId.isNotEmpty) {
      _seedIfEmpty(userId);
    }

    final now = DateTime.now();
    final groupsAsync = ref.watch(categoryGroupsProvider(
      (userId: userId, type: _isExpense ? 'expense' : 'income'),
    ));
    final budgetedGroupIdsAsync = ref.watch(
      budgetedGroupIdsProvider((month: now.month, year: now.year)),
    );
    final budgetedGroupIds = budgetedGroupIdsAsync.value ?? {};

    return Container(
      padding: EdgeInsets.only(
        top: 16,
        left: 24,
        right: 24,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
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
          
          Text(
            'NUEVO PRESUPUESTO',
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(
              color: AppColors.textSubtitle,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.2,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 16),

          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const Text(
                '\$',
                style: TextStyle(
                  fontSize: 48,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: 16),
              IntrinsicWidth(
                child: TextField(
                  controller: _amountController,
                  autofocus: true,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  style: const TextStyle(
                    fontSize: 48,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textBody,
                  ),
                  decoration: const InputDecoration(
                    hintText: '0.00',
                    hintStyle: TextStyle(color: AppColors.textSubtitle),
                    border: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Gasto / Ingreso Toggle
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() {
                      _isExpense = true;
                      _selectedGroupId = null;
                    }),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      decoration: BoxDecoration(
                        color: _isExpense
                            ? AppColors.surfaceLight
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Text(
                        'Gasto',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: _isExpense
                              ? AppColors.primary
                              : AppColors.textSubtitle,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() {
                      _isExpense = false;
                      _selectedGroupId = null;
                    }),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      decoration: BoxDecoration(
                        color: !_isExpense
                            ? AppColors.surfaceLight
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Text(
                        'Ingreso',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: !_isExpense
                              ? AppColors.primary
                              : AppColors.textSubtitle,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          Text(
            'GRUPO',
            style: GoogleFonts.inter(
              color: AppColors.textSubtitle,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.2,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 12),

          _buildGroupsGrid(groupsAsync, budgetedGroupIds),

          const SizedBox(height: 24),

          ElevatedButton(
            onPressed: (_isSaving || _selectedGroupId == null) ? null : _saveBudget,
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
              backgroundColor: AppColors.primary,
              foregroundColor: AppColors.background,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (_isSaving)
                  const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.background,
                    ),
                  )
                else ...[
                  const Icon(LucideIcons.check),
                  const SizedBox(width: 8),
                  const Text('Crear Presupuesto'),
                ],
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

  Widget _buildGroupsGrid(
    AsyncValue<List<CategoryGroup>> groupsAsync,
    Set<String> budgetedGroupIds,
  ) {
    return groupsAsync.when(
      data: (groups) => GridView.builder(
        key: const ValueKey('groups_grid'),
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 0.9,
        ),
        itemCount: groups.length + 1,
        itemBuilder: (context, index) {
          if (index == groups.length) {
            return _buildAddTile(
              label: 'Nuevo Grupo',
              icon: LucideIcons.plus,
              onTap: () => _openNewCategory(isGroup: true),
            );
          }
          final group = groups[index];
          final color = hexToColor(group.colorHex);
          final isAlreadyBudgeted = budgetedGroupIds.contains(group.id);
          return _buildGridTile(
            label: group.name,
            icon: getIconData(group.iconName),
            color: color,
            isSelected: _selectedGroupId == group.id,
            isDisabled: isAlreadyBudgeted,
            onTap: isAlreadyBudgeted
                ? null
                : () => setState(() {
                      _selectedGroupId = group.id;
                    }),
          );
        },
      ),
      loading: () => const SizedBox(
          height: 150, child: Center(child: CircularProgressIndicator())),
      error: (e, _) => Center(child: Text('Error: $e')),
    );
  }

  Widget _buildGridTile({
    required String label,
    required IconData icon,
    required Color color,
    required bool isSelected,
    bool isDisabled = false,
    VoidCallback? onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        decoration: BoxDecoration(
          color: isDisabled
              ? AppColors.surfaceLight.withOpacity(0.2)
              : isSelected
                  ? color.withOpacity(0.2)
                  : AppColors.surfaceLight.withOpacity(0.5),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected && !isDisabled ? color : Colors.transparent,
            width: 2,
          ),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  icon,
                  color: isDisabled ? AppColors.textSubtitle.withOpacity(0.35) : color,
                  size: 28,
                ),
                const SizedBox(height: 8),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: isSelected && !isDisabled ? FontWeight.bold : FontWeight.normal,
                    color: isDisabled
                        ? AppColors.textSubtitle.withOpacity(0.35)
                        : isSelected
                            ? AppColors.textBody
                            : AppColors.textSubtitle,
                  ),
                ),
              ],
            ),
            if (isDisabled)
              Positioned(
                bottom: 6,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppColors.background.withOpacity(0.85),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: const Text(
                    'Ya presupuestado',
                    style: TextStyle(
                      fontSize: 7,
                      color: AppColors.textSubtitle,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildAddTile({
    required String label,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.inputBorder, style: BorderStyle.solid),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: AppColors.textSubtitle, size: 24),
            const SizedBox(height: 4),
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 10, color: AppColors.textSubtitle),
            ),
          ],
        ),
      ),
    );
  }

  void _openNewCategory({required bool isGroup, String? groupId}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => NewCategorySheet(
        initialIsExpense: _isExpense,
        isHierarchical: true,
        parentId: groupId,
        creatingGroup: isGroup,
      ),
    );
  }
}

