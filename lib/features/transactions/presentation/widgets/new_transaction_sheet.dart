import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:app_finanzas/core/theme/app_colors.dart';
import 'package:app_finanzas/core/providers/database_provider.dart';
import 'package:app_finanzas/core/constants/category_icon_bank.dart';
import 'package:app_finanzas/features/auth/presentation/providers/auth_provider.dart';
import 'package:app_finanzas/features/transactions/presentation/providers/transaction_provider.dart';
import 'package:app_finanzas/features/transactions/presentation/providers/category_provider.dart';
import 'package:app_finanzas/features/transactions/presentation/widgets/new_category_sheet.dart';
import 'package:app_finanzas/core/database/app_database.dart';
import 'package:drift/drift.dart' as drift;

import 'package:app_finanzas/core/services/sync_service.dart';
import 'package:app_finanzas/features/transactions/domain/models/transaction_with_category.dart';

class NewTransactionSheet extends ConsumerStatefulWidget {
  final TransactionWithCategory? transactionToEdit;

  const NewTransactionSheet({super.key, this.transactionToEdit});

  @override
  ConsumerState<NewTransactionSheet> createState() =>
      _NewTransactionSheetState();
}

enum DrillDownStep { groups, subcategories }

class _NewTransactionSheetState extends ConsumerState<NewTransactionSheet> {
  late final TextEditingController _amountController;
  late final TextEditingController _noteController;
  late bool _isExpense;
  String? _selectedGroupId;
  String? _selectedSubcategoryId;
  bool _isSaving = false;
  bool _showSuccess = false;
  bool _seeded = false;
  DrillDownStep _currentStep = DrillDownStep.groups;

  @override
  void initState() {
    super.initState();
    final editTx = widget.transactionToEdit;
    
    _amountController = TextEditingController(
      text: editTx != null ? editTx.transaction.amount.toStringAsFixed(2) : '',
    );
    _noteController = TextEditingController(
      text: editTx != null ? editTx.transaction.note : '',
    );
    _isExpense = editTx != null ? editTx.transaction.isExpense : true;
    _selectedGroupId = editTx?.group?.id;
    _selectedSubcategoryId = editTx?.category?.id;
    
    if (_selectedGroupId != null) {
      _currentStep = DrillDownStep.subcategories;
    }
  }

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  /// Seeds default hierarchical categories into the DB if the user has none yet.
  Future<void> _seedIfEmpty(String userId) async {
    if (_seeded) return;
    _seeded = true;

    final dao = ref.read(categoryDaoProvider);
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

  Future<void> _saveTransaction() async {
    final amountText = _amountController.text.replaceAll(',', '.');
    final amount = double.tryParse(amountText);

    if (amount == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Por favor, ingresa un monto válido')),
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

    if (_selectedGroupId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Por favor, selecciona una categoría')),
      );
      return;
    }

    setState(() => _isSaving = true);

    final dao = ref.read(transactionDaoProvider);
    final categoryDao = ref.read(databaseProvider).categoryDao;

    try {
      String finalCategoryId = _selectedSubcategoryId ?? '';

      if (finalCategoryId.isEmpty && _selectedGroupId != null) {
        // Resolve to general category
        final generalCat = await categoryDao.getOrCreateGeneralCategory(
          _selectedGroupId!,
          authState.user!.id,
        );
        finalCategoryId = generalCat.id;
      }
      if (widget.transactionToEdit != null) {
        await dao.updateTransaction(
          widget.transactionToEdit!.transaction.id,
          TransactionsCompanion(
            title: drift.Value(_noteController.text.isNotEmpty
                ? _noteController.text
                : 'Transacción'),
            amount: drift.Value(amount),
            isExpense: drift.Value(_isExpense),
            categoryId: drift.Value(finalCategoryId),
            note: drift.Value(_noteController.text),
            isSynced: const drift.Value(false),
          ),
        );
      } else {
        await dao
            .insertTransaction(
              TransactionsCompanion.insert(
                userId: authState.user!.id,
                title: _noteController.text.isNotEmpty
                    ? _noteController.text
                    : 'Transacción',
                amount: amount,
                isExpense: drift.Value(_isExpense),
                categoryId: drift.Value(finalCategoryId),
                note: drift.Value(_noteController.text),
                date: DateTime.now(),
              ),
            )
            .timeout(const Duration(seconds: 4));
      }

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
          Icon(LucideIcons.checkCircle, color: AppColors.primary, size: 80),
          const SizedBox(height: 16),
          Text(
            '¡Guardado!',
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

    final groupsAsync = ref.watch(categoryGroupsProvider(
      (userId: userId, type: _isExpense ? 'expense' : 'income'),
    ));

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      child: SingleChildScrollView(
        padding: EdgeInsets.only(
          top: 16,
          left: 24,
          right: 24,
          bottom: MediaQuery.of(context).viewInsets.bottom + 24,
        ),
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
              widget.transactionToEdit != null
                  ? 'EDITAR TRANSACCIÓN'
                  : (_isExpense ? 'NUEVA TRANSACCIÓN' : 'NUEVO INGRESO'),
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
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    style: const TextStyle(
                      fontSize: 48,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textBody,
                    ),
                    decoration: const InputDecoration(
                      hintText: '0.00',
                      hintStyle: TextStyle(color: AppColors.textSubtitle),
                      border: InputBorder.none,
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
                        _selectedSubcategoryId = null;
                        _currentStep = DrillDownStep.groups;
                      }),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        decoration: BoxDecoration(
                          color: _isExpense
                              ? AppColors.surfaceLight
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          'Gasto',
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
                        _selectedSubcategoryId = null;
                        _currentStep = DrillDownStep.groups;
                      }),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        decoration: BoxDecoration(
                          color: !_isExpense
                              ? AppColors.surfaceLight
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          'Ingreso',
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

            // Header with Back Button
            Row(
              children: [
                if (_currentStep == DrillDownStep.subcategories)
                  IconButton(
                    icon: const Icon(LucideIcons.arrowLeft,
                        color: AppColors.primary),
                    onPressed: () => setState(() {
                      _currentStep = DrillDownStep.groups;
                      _selectedSubcategoryId = null;
                    }),
                  ),
                Text(
                  _currentStep == DrillDownStep.groups ? 'GRUPO' : 'SUBCATEGORÍA',
                  style: GoogleFonts.inter(
                    color: AppColors.textSubtitle,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.2,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Drill-down Grid with AnimatedSwitcher
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              transitionBuilder: (Widget child, Animation<double> animation) {
                return SlideTransition(
                  position: Tween<Offset>(
                    begin: const Offset(0.2, 0.0),
                    end: Offset.zero,
                  ).animate(animation),
                  child: FadeTransition(opacity: animation, child: child),
                );
              },
              child: _currentStep == DrillDownStep.groups
                  ? _buildGroupsGrid(groupsAsync)
                  : _buildSubcategoriesGrid(_selectedGroupId!),
            ),

            const SizedBox(height: 16),

            // Optional Note
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(16),
              ),
              child: TextField(
                controller: _noteController,
                style: const TextStyle(color: AppColors.textBody),
                decoration: const InputDecoration(
                  icon: Icon(LucideIcons.alignLeft,
                      color: AppColors.textSubtitle, size: 20),
                  hintText: 'Añadir nota (opcional)',
                  hintStyle: TextStyle(color: AppColors.textSubtitle),
                  border: InputBorder.none,
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Save Button
            ElevatedButton(
              onPressed:
                  (_isSaving || _selectedGroupId == null) ? null : _saveTransaction,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.background,
                disabledBackgroundColor: AppColors.primary.withOpacity(0.3),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16)),
              ),
              child: _isSaving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: AppColors.background))
                  : Text(widget.transactionToEdit != null 
                        ? 'Actualizar' 
                        : (_isExpense ? 'Guardar Transacción' : 'Guardar Ingreso')),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGroupsGrid(AsyncValue<List<CategoryGroup>> groupsAsync) {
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
          return _buildGridTile(
            label: group.name,
            icon: getIconData(group.iconName),
            color: color,
            isSelected: _selectedGroupId == group.id,
            onTap: () => setState(() {
              _selectedGroupId = group.id;
              _currentStep = DrillDownStep.subcategories;
            }),
          );
        },
      ),
      loading: () => const SizedBox(
          height: 150, child: Center(child: CircularProgressIndicator())),
      error: (e, _) => Center(child: Text('Error: $e')),
    );
  }

  Widget _buildSubcategoriesGrid(String groupId) {
    return ref.watch(subcategoriesProvider(groupId)).when(
          data: (subcats) => GridView.builder(
            key: ValueKey('subcats_grid_$groupId'),
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 0.9,
            ),
            itemCount: subcats.length + 2,
            itemBuilder: (context, index) {
              if (index == 0) {
                return _buildGridTile(
                  label: 'General',
                  icon: LucideIcons.tag,
                  color: AppColors.primary,
                  isSelected: _selectedSubcategoryId == null,
                  onTap: () => setState(() => _selectedSubcategoryId = null),
                );
              }
              if (index == subcats.length + 1) {
                return _buildAddTile(
                  label: 'Nueva Subcat.',
                  icon: LucideIcons.plus,
                  onTap: () =>
                      _openNewCategory(isGroup: false, groupId: groupId),
                );
              }
              final sub = subcats[index - 1];
              return _buildGridTile(
                label: sub.name,
                icon: getIconData(sub.iconName ?? 'tag'),
                color: AppColors.primary,
                isSelected: _selectedSubcategoryId == sub.id,
                onTap: () => setState(() => _selectedSubcategoryId = sub.id),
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
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        decoration: BoxDecoration(
          color: isSelected
              ? color.withOpacity(0.2)
              : AppColors.surfaceLight.withOpacity(0.5),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? color : Colors.transparent,
            width: 2,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 28),
            const SizedBox(height: 8),
            Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 11,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                color: isSelected ? AppColors.textBody : AppColors.textSubtitle,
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
