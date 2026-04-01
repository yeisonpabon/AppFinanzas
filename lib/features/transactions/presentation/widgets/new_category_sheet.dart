import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:app_finanzas/core/theme/app_colors.dart';
import 'package:app_finanzas/core/constants/category_icon_bank.dart';
import 'package:app_finanzas/core/database/app_database.dart';
import 'package:app_finanzas/features/auth/presentation/providers/auth_provider.dart';
import 'package:app_finanzas/features/transactions/presentation/providers/category_provider.dart';
import 'package:app_finanzas/core/services/sync_service.dart';
import 'package:drift/drift.dart' as drift;

class NewCategorySheet extends ConsumerStatefulWidget {
  final bool initialIsExpense;
  final bool isHierarchical;
  final String? parentId;
  final bool creatingGroup;

  const NewCategorySheet({
    super.key,
    this.initialIsExpense = true,
    this.isHierarchical = false,
    this.parentId,
    this.creatingGroup = true,
  });

  @override
  ConsumerState<NewCategorySheet> createState() => _NewCategorySheetState();
}

class _NewCategorySheetState extends ConsumerState<NewCategorySheet> {
  final TextEditingController _nameController = TextEditingController();
  bool _isExpense = true;
  String _selectedIconName = 'tag';
  Color _selectedColor = const Color(0xFF00FF87);
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _isExpense = widget.initialIsExpense;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _saveCategory() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Por favor, ingresa un nombre')),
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

    try {
      final dao = ref.read(categoryDaoProvider);
      // Logic for hierarchical or flat
      if (widget.isHierarchical) {
        if (widget.creatingGroup) {
          await dao.insertGroup(
            CategoryGroupsCompanion.insert(
              id: '${authState.user!.id}_${name.toLowerCase().replaceAll(' ', '_')}_${DateTime.now().millisecondsSinceEpoch}',
              userId: authState.user!.id,
              name: name,
              type: _isExpense ? 'expense' : 'income',
              iconName: drift.Value(_selectedIconName),
              colorHex: drift.Value(colorToHex(_selectedColor)),
            ),
          );
        } else {
          if (widget.parentId == null) throw Exception('GroupId is required for subcategories');
          await dao.insertSubcategory(
            CategoriesCompanion.insert(
              id: '${widget.parentId}_${name.toLowerCase().replaceAll(' ', '_')}_${DateTime.now().millisecondsSinceEpoch}',
              groupId: widget.parentId!,
              name: name,
              iconName: drift.Value(_selectedIconName),
            ),
          );
        }
      } else {
        // Fallback or legacy (can be removed later)
        // For now, let's treat it as hierarchical group if called without flags
        await dao.insertGroup(
          CategoryGroupsCompanion.insert(
             id: '${authState.user!.id}_${name.toLowerCase().replaceAll(' ', '_')}_${DateTime.now().millisecondsSinceEpoch}',
            userId: authState.user!.id,
            name: name,
            type: _isExpense ? 'expense' : 'income',
            iconName: drift.Value(_selectedIconName),
            colorHex: drift.Value(colorToHex(_selectedColor)),
          ),
        );
      }

      // Trigger background sync
      ref.read(syncServiceProvider).pushLocalChanges(authState.user!.id);

      if (mounted && Navigator.canPop(context)) {
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSaving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al guardar: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final iconEntries = kIconBank.entries.toList();
    final isGroup = widget.creatingGroup;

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
              isGroup ? 'NUEVO GRUPO' : 'NUEVA SUBCATEGORÍA',
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                color: AppColors.textSubtitle,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.2,
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 20),

            if (isGroup) ...[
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
                        onTap: () => setState(() => _isExpense = true),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          decoration: BoxDecoration(
                            color: _isExpense ? AppColors.surfaceLight : Colors.transparent,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            'Gasto',
                            style: TextStyle(
                              color: _isExpense ? AppColors.primary : AppColors.textSubtitle,
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: GestureDetector(
                        onTap: () => setState(() => _isExpense = false),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          decoration: BoxDecoration(
                            color: !_isExpense ? AppColors.surfaceLight : Colors.transparent,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            'Ingreso',
                            style: TextStyle(
                              color: !_isExpense ? AppColors.primary : AppColors.textSubtitle,
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
            ],

            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(16),
              ),
              child: TextField(
                controller: _nameController,
                autofocus: true,
                style: const TextStyle(color: AppColors.textBody),
                decoration: InputDecoration(
                  icon: Icon(
                    isGroup ? LucideIcons.tag : LucideIcons.pencil,
                    color: AppColors.textSubtitle,
                    size: 18,
                  ),
                  hintText: isGroup ? 'Nombre del grupo' : 'Nombre de subcategoría',
                  hintStyle: const TextStyle(color: AppColors.textSubtitle),
                  border: InputBorder.none,
                ),
                onChanged: (v) => setState(() {}),
              ),
            ),
            const SizedBox(height: 20),
            if (isGroup) ...[
              Text(
                'ELIGE UN COLOR',
                style: GoogleFonts.inter(
                  color: AppColors.textSubtitle,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.2,
                  fontSize: 11,
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: kCategoryPalette.map((color) {
                  final isSelected =
                      _selectedColor.toARGB32() == color.toARGB32();
                  return GestureDetector(
                    onTap: () => setState(() => _selectedColor = color),
                    child: Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: color,
                        border: isSelected
                            ? Border.all(color: Colors.white, width: 2.5)
                            : null,
                      ),
                      child: isSelected
                          ? const Icon(LucideIcons.check,
                              color: Colors.white, size: 16)
                          : null,
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 20),
            ],

            Text(
              'ELIGE UN ÍCONO',
              style: GoogleFonts.inter(
                color: AppColors.textSubtitle,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.2,
                fontSize: 11,
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 180,
              child: GridView.builder(
                physics: const BouncingScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 6,
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                  childAspectRatio: 1,
                ),
                itemCount: iconEntries.length,
                itemBuilder: (context, index) {
                  final entry = iconEntries[index];
                  final isSelected = _selectedIconName == entry.key;
                  final displayColor = isGroup ? _selectedColor : AppColors.primary;
                  return GestureDetector(
                    onTap: () => setState(() => _selectedIconName = entry.key),
                    child: Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: isSelected
                            ? displayColor.withAlpha(50)
                            : AppColors.background,
                        border: Border.all(
                            color: isSelected ? displayColor : Colors.transparent,
                            width: 2),
                      ),
                      child: Icon(entry.value,
                          color: isSelected ? displayColor : AppColors.textSubtitle,
                          size: 20),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 16),

            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isGroup
                          ? _selectedColor.withAlpha(40)
                          : AppColors.primary.withAlpha(40),
                    ),
                    child: Icon(
                      getIconData(_selectedIconName),
                      color: isGroup ? _selectedColor : AppColors.primary,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _nameController.text.isEmpty ? 'Vista previa' : _nameController.text,
                          style: const TextStyle(color: AppColors.textBody, fontWeight: FontWeight.bold, fontSize: 15),
                        ),
                        Text(
                          isGroup ? (_isExpense ? 'Gasto' : 'Ingreso') : 'Subcategoría',
                          style: const TextStyle(color: AppColors.textSubtitle, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            ElevatedButton(
              onPressed: _isSaving ? null : _saveCategory,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                backgroundColor: isGroup ? _selectedColor : AppColors.primary,
                foregroundColor: isGroup ? Colors.black87 : Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
              child: _isSaving
                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black87))
                  : Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(LucideIcons.plus, size: 18),
                        const SizedBox(width: 8),
                        Text(isGroup ? 'Crear Grupo' : 'Crear Subcategoría', style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 15)),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
