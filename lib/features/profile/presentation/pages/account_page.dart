import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:csv/csv.dart';
import 'package:file_saver/file_saver.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../transactions/presentation/providers/transaction_provider.dart';
import '../../../auth/presentation/pages/login_page.dart';
import '../../../../core/services/sync_service.dart';

class AccountPage extends ConsumerStatefulWidget {
  const AccountPage({super.key});

  @override
  ConsumerState<AccountPage> createState() => _AccountPageState();
}

class _AccountPageState extends ConsumerState<AccountPage> {
  bool _isSyncing = false;

  Future<void> _syncData() async {
    final authState = ref.read(authProvider);
    if (authState.user == null) return;

    if (_isSyncing) return;

    setState(() => _isSyncing = true);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Sincronizando datos...')),
    );

    try {
      final success = await ref.read(syncServiceProvider).syncAll(authState.user!.id);
      
      if (mounted) {
        setState(() => _isSyncing = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(success ? '¡Sincronización completada!' : 'Hubo un problema al sincronizar algunos datos.'),
            backgroundColor: success ? AppColors.primary : Colors.orangeAccent,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSyncing = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error crítico en sincronización: $e'), backgroundColor: Colors.redAccent),
        );
      }
    }
  }

  Future<void> _updateName(BuildContext context, String currentName) async {
    final controller = TextEditingController(text: currentName);
    final newName = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Actualizar Nombre', style: TextStyle(color: AppColors.textBody)),
        content: TextField(
          controller: controller,
          style: const TextStyle(color: AppColors.textBody),
          decoration: const InputDecoration(
            hintText: 'Nuevo nombre',
            hintStyle: TextStyle(color: AppColors.textSubtitle),
            enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: AppColors.inputBorder)),
            focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: AppColors.primary)),
          ),
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar', style: TextStyle(color: AppColors.textSubtitle)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const Text('Guardar', style: TextStyle(color: AppColors.primary)),
          ),
        ],
      ),
    );

    if (newName != null && newName.isNotEmpty && newName != currentName) {
      await ref.read(authProvider.notifier).updateProfile(name: newName);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Nombre actualizado exitosamente')),
        );
      }
    }
  }

  Future<void> _updateEmail(BuildContext context, String currentEmail) async {
    final controller = TextEditingController(text: currentEmail);
    final newEmail = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Actualizar Correo', style: TextStyle(color: AppColors.textBody)),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.emailAddress,
          style: const TextStyle(color: AppColors.textBody),
          decoration: const InputDecoration(
            hintText: 'Nuevo correo',
            hintStyle: TextStyle(color: AppColors.textSubtitle),
            enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: AppColors.inputBorder)),
            focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: AppColors.primary)),
          ),
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar', style: TextStyle(color: AppColors.textSubtitle)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const Text('Actualizar', style: TextStyle(color: AppColors.primary)),
          ),
        ],
      ),
    );

    if (newEmail != null && newEmail.isNotEmpty && newEmail != currentEmail) {
      await ref.read(authProvider.notifier).updateEmail(newEmail);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Se ha enviado un enlace de confirmación a tu correo (u ocurrirá según config de Supabase).')),
        );
      }
    }
  }

  Future<void> _uploadAvatar() async {
    final picker = ImagePicker();
    final XFile? image = await picker.pickImage(source: ImageSource.gallery, maxWidth: 800);
    if (image == null) return;

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Subiendo imagen...')),
    );

    try {
      final user = ref.read(authProvider).user;
      if (user == null) return;

      final bytes = await image.readAsBytes();
      final fileExt = image.name.split('.').last.isEmpty ? 'jpg' : image.name.split('.').last;
      
      final fileName = '${DateTime.now().millisecondsSinceEpoch}.$fileExt';
      final filePath = '${user.id}/$fileName';

      await Supabase.instance.client.storage.from('avatars').uploadBinary(
        filePath, 
        bytes,
        fileOptions: FileOptions(contentType: image.mimeType ?? 'image/$fileExt', upsert: true),
      );

      final imageUrl = Supabase.instance.client.storage.from('avatars').getPublicUrl(filePath);

      await ref.read(authProvider.notifier).updateProfile(avatarUrl: imageUrl);
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Foto de perfil actualizada')),
        );
      }
    } catch(e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al subir la foto: $e. Verifica que el bucket "avatars" existe en Supabase.')),
        );
      }
    }
  }

  Future<void> _deleteAccount() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Eliminar Cuenta', style: TextStyle(color: Color(0xFFFF5252))),
        content: const Text(
          '¿Estás seguro de que deseas eliminar tu cuenta de forma permanente? Esta acción borrará todos tus datos y no se puede deshacer.',
          style: TextStyle(color: AppColors.textBody),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar', style: TextStyle(color: AppColors.textSubtitle)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Eliminar', style: TextStyle(color: Color(0xFFFF5252), fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Eliminando cuenta...')),
      );
      
      await ref.read(authProvider.notifier).deleteAccount();
      
      if (mounted) {
        // Redirigir a login
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (context) => const LoginPage()),
          (route) => false,
        );
      }
    }
  }

  Future<void> _exportData() async {
    try {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Generando reporte...')),
      );

      final transactions = await ref.read(transactionsProvider.future);
      
      List<List<dynamic>> rows = [];
      rows.add(["Fecha", "Titulo", "Monto", "Tipo", "Categoria", "Nota"]);
      
      for (var t in transactions) {
         rows.add([
           t.transaction.date.toIso8601String(),
           t.transaction.title,
           t.transaction.amount,
           t.transaction.isExpense ? "Gasto" : "Ingreso",
           t.category?.name ?? "Sin categoria",
           t.transaction.note ?? ""
         ]);
      }
      
      String csvStr = Csv().encode(rows);
      
      final fileName = "AppFinanzas_Reporte_${DateTime.now().millisecondsSinceEpoch}";
      
      await FileSaver.instance.saveFile(
        name: fileName,
        bytes: Uint8List.fromList(utf8.encode(csvStr)),
        fileExtension: "csv",
        mimeType: MimeType.csv,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Datos exportados exitosamente')),
        );
      }
    } catch(e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al exportar datos: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final user = authState.user;
    
    final displayName = user?.userMetadata?['display_name'] as String? 
        ?? (user?.email != null ? user!.email!.split('@')[0] : 'Usuario');
    
    final email = user?.email ?? 'No disponible';
    final avatarUrl = user?.userMetadata?['avatar_url'] as String?;

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
          child: Column(
            children: [
              // Top Bar
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  GestureDetector(
                    onTap: () {
                      Navigator.pop(context);
                    },
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(LucideIcons.arrowLeft, color: AppColors.textBody, size: 24),
                    ),
                  ),
                  Text(
                    'Cuenta',
                    style: GoogleFonts.inter(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textBody,
                    ),
                  ),
                  const SizedBox(width: 40), // Spacer
                ],
              ),
              const SizedBox(height: 32),

              // Avatar with Edit Button
              GestureDetector(
                onTap: _uploadAvatar,
                child: Stack(
                  alignment: Alignment.bottomRight,
                  children: [
                    Container(
                      width: 120,
                      height: 120,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: const LinearGradient(
                          colors: [
                            Color(0xFF2A3D33),
                            Color(0xFF1A2F23),
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        border: Border.all(color: AppColors.primary.withAlpha(80), width: 3),
                        image: avatarUrl != null 
                          ? DecorationImage(image: NetworkImage(avatarUrl), fit: BoxFit.cover)
                          : null,
                      ),
                      child: avatarUrl == null 
                        ? const Icon(LucideIcons.user, color: AppColors.textBody, size: 56)
                        : null,
                    ),
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        shape: BoxShape.circle,
                        border: Border.all(color: AppColors.background, width: 3),
                      ),
                      child: const Icon(LucideIcons.camera, color: AppColors.background, size: 16),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 32),

              const Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Datos Personales',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textBody,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              const Divider(color: AppColors.inputBorder),
              const SizedBox(height: 8),

              // Name Field
              _buildActionItem(
                title: 'Nombre',
                subtitle: displayName,
                icon: LucideIcons.user,
                onTap: () => _updateName(context, displayName),
              ),
              
              // Email Field
              _buildActionItem(
                title: 'Correo Electrónico / Teléfono',
                subtitle: email,
                icon: LucideIcons.mail,
                onTap: () => _updateEmail(context, email),
              ),

              const SizedBox(height: 32),
              
              const Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Datos y Seguridad',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textBody,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              const Divider(color: AppColors.inputBorder),
              const SizedBox(height: 8),

              // Export Data
              _buildActionItem(
                title: 'Exportar Datos',
                subtitle: 'Descarga un reporte (CSV) de transacciones',
                icon: LucideIcons.download,
                onTap: _exportData,
              ),

              // Sync Data
              _buildActionItem(
                title: 'Sincronizar con la Nube',
                subtitle: 'Subir cambios locales y bajar datos remotos',
                icon: LucideIcons.refreshCw,
                onTap: _syncData,
              ),

              const SizedBox(height: 32),

              // Delete Account
              GestureDetector(
                onTap: _deleteAccount,
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 18),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFF5252).withAlpha(25),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(LucideIcons.trash2, color: Color(0xFFFF5252), size: 20),
                      SizedBox(width: 12),
                      Text(
                        'Eliminar Cuenta',
                        style: TextStyle(
                          color: Color(0xFFFF5252), 
                          fontSize: 16, 
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildActionItem({
    required String title,
    required String subtitle,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.surfaceLight,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: AppColors.textBody, size: 20),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 14,
                      color: AppColors.textSubtitle,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textBody,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const Icon(LucideIcons.chevronRight, color: AppColors.textSubtitle, size: 20),
          ],
        ),
      ),
    );
  }
}
