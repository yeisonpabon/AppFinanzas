import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../home/presentation/pages/home_page.dart';
import '../../../budgets/presentation/pages/budgets_page.dart';
import '../../../analysis/presentation/pages/analysis_page.dart';
import '../../../auth/presentation/pages/login_page.dart';
import 'account_page.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../home/presentation/providers/streak_provider.dart';
import '../../../transactions/presentation/providers/transaction_provider.dart';

class ProfilePage extends ConsumerWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authProvider);
    final user = authState.user;
    final userId = user?.id ?? '';
    
    // Default name fallback
    final displayName = user?.userMetadata?['display_name'] as String? 
        ?? (user?.email != null ? user!.email!.split('@')[0] : 'Usuario');

    final streakAsync = ref.watch(userStreakProvider(userId));
    final txAsync = ref.watch(transactionsProvider);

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
                      if (Navigator.canPop(context)) {
                        Navigator.pop(context);
                      } else {
                        Navigator.pushReplacement(
                          context,
                          PageRouteBuilder(
                            pageBuilder: (context, a1, a2) => const HomePage(),
                            transitionDuration: Duration.zero,
                            reverseTransitionDuration: Duration.zero,
                          ),
                        );
                      }
                    },
                    child: const Icon(LucideIcons.arrowLeft, color: AppColors.textBody, size: 24),
                  ),
                  Text(
                    'Mi Perfil',
                    style: GoogleFonts.inter(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textBody,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withAlpha(30),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(LucideIcons.pencil, color: AppColors.primary, size: 18),
                  ),
                ],
              ),
              const SizedBox(height: 32),

              // Avatar
              Stack(
                alignment: Alignment.bottomCenter,
                clipBehavior: Clip.none,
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
                      image: user?.userMetadata?['avatar_url'] != null
                        ? DecorationImage(
                            image: NetworkImage(user!.userMetadata!['avatar_url']),
                            fit: BoxFit.cover,
                          )
                        : null,
                    ),
                    child: user?.userMetadata?['avatar_url'] == null
                      ? const Icon(LucideIcons.user, color: AppColors.textBody, size: 56)
                      : null,
                  ),
                  Positioned(
                    bottom: -12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: AppColors.inputBorder),
                      ),
                      child: streakAsync.when(
                        data: (streak) {
                          final currentStreak = streak?.currentStreak ?? 0;
                          return Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Text('🔥', style: TextStyle(fontSize: 14)),
                              const SizedBox(width: 4),
                              Text(
                                '$currentStreak ${currentStreak == 1 ? 'día' : 'días'} racha',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.textBody,
                                ),
                              ),
                            ],
                          );
                        },
                        loading: () => const SizedBox(
                          height: 16, width: 16, 
                          child: CircularProgressIndicator(strokeWidth: 2)
                        ),
                        error: (_, __) => const Text('Error', style: TextStyle(color: Colors.red)),
                      )
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 28),

              // Name
              Text(
                _capitalize(displayName),
                style: const TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textBody,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                user?.createdAt != null 
                  ? 'Miembro desde ${DateTime.parse(user!.createdAt).year}'
                  : 'Miembro reciente',
                style: const TextStyle(fontSize: 14, color: AppColors.textSubtitle),
              ),
              const SizedBox(height: 24),

              // Stats Cards Row
              Row(
                children: [
                  // Total Ahorrado
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: txAsync.when(
                        data: (transactions) {
                          double totalIncome = 0;
                          double totalExpense = 0;
                          
                          for (var t in transactions) {
                            if (t.transaction.isExpense) {
                              totalExpense += t.transaction.amount;
                            } else {
                              totalIncome += t.transaction.amount;
                            }
                          }
                          
                          final savings = totalIncome - totalExpense;
                          final isPositive = savings >= 0;

                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    'TOTAL AHORRADO',
                                    style: GoogleFonts.inter(
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.textSubtitle,
                                      letterSpacing: 0.8,
                                    ),
                                  ),
                                  Icon(
                                    isPositive ? LucideIcons.trendingUp : LucideIcons.trendingDown, 
                                    color: isPositive ? AppColors.primary : Colors.redAccent, 
                                    size: 16
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                '\$${savings.abs().toStringAsFixed(0)}',
                                style: const TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.textBody,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  Icon(
                                    isPositive ? LucideIcons.trendingUp : LucideIcons.trendingDown, 
                                    color: isPositive ? AppColors.primary : Colors.redAccent, 
                                    size: 12
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    isPositive ? 'Balance (+)' : 'Balance (-)',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: isPositive ? AppColors.primary : Colors.redAccent,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          );
                        },
                        loading: () => const Center(child: CircularProgressIndicator()),
                        error: (_, __) => const SizedBox(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  // Nivel
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: streakAsync.when(
                        data: (streak) {
                          int currentStreak = streak?.currentStreak ?? 0;
                          String level = 'Novato';
                          String topPercent = 'Top 90% global';
                          
                          if (currentStreak > 30) {
                            level = 'Maestro';
                            topPercent = 'Top 1% global';
                          } else if (currentStreak > 14) {
                            level = 'Experto';
                            topPercent = 'Top 5% global';
                          } else if (currentStreak > 7) {
                            level = 'Avanzado';
                            topPercent = 'Top 20% global';
                          } else if (currentStreak > 3) {
                            level = 'Intermedio';
                            topPercent = 'Top 50% global';
                          }

                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    'NIVEL',
                                    style: GoogleFonts.inter(
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.textSubtitle,
                                      letterSpacing: 0.8,
                                    ),
                                  ),
                                  const Icon(LucideIcons.trophy, color: Color(0xFFB388FF), size: 16),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                level,
                                style: const TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFFB388FF),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                topPercent,
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: AppColors.textSubtitle,
                                ),
                              ),
                            ],
                          );
                        },
                        loading: () => const Center(child: CircularProgressIndicator()),
                        error: (_, __) => const SizedBox(),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 32),

              // Settings Section
              const Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Ajustes',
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

              _buildSettingsItem(LucideIcons.user, 'Cuenta', onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const AccountPage()),
                );
              }),
              _buildSettingsItem(LucideIcons.bell, 'Notificaciones', hasNotification: true),
              _buildSettingsItem(LucideIcons.lock, 'Seguridad'),
              _buildSettingsItem(LucideIcons.banknote, 'Cambio de Divisa', trailing: 'USD (\$)'),
              _buildSettingsItem(LucideIcons.hardDrive, 'Copia de Seguridad'),

              const SizedBox(height: 8),

              // Logout Button
              GestureDetector(
                onTap: () async {
                  await ref.read(authProvider.notifier).signOut();
                  if (!context.mounted) return;
                  Navigator.pushAndRemoveUntil(
                    context,
                    MaterialPageRoute(builder: (context) => const LoginPage()),
                    (route) => false,
                  );
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFF5252).withAlpha(25),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(LucideIcons.logOut, color: Color(0xFFFF5252), size: 20),
                      ),
                      const SizedBox(width: 16),
                      const Text(
                        'Cerrar Sesión',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFFFF5252),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 80),
            ],
          ),
        ),
      ),
      bottomNavigationBar: _buildBottomNav(context),
    );
  }

  String _capitalize(String text) {
    if (text.isEmpty) return text;
    return text[0].toUpperCase() + text.substring(1);
  }

  Widget _buildSettingsItem(IconData icon, String title, {bool hasNotification = false, String? trailing, VoidCallback? onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.surfaceLight,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: AppColors.textBody, size: 20),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textBody,
                ),
              ),
            ),
            if (trailing != null)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: Text(
                  trailing,
                  style: const TextStyle(fontSize: 13, color: AppColors.textSubtitle),
                ),
              ),
            if (hasNotification)
              Container(
                width: 8,
                height: 8,
                margin: const EdgeInsets.only(right: 12),
                decoration: const BoxDecoration(
                  color: Color(0xFFFF5252),
                  shape: BoxShape.circle,
                ),
              ),
            const Icon(LucideIcons.chevronRight, color: AppColors.textSubtitle, size: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomNav(BuildContext context) {
    return Container(
      padding: const EdgeInsets.only(top: 12, bottom: 24),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(
          top: BorderSide(color: AppColors.inputBorder, width: 1),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _buildNavItem(context, LucideIcons.home, 'Inicio', false, const HomePage()),
          _buildNavItem(context, LucideIcons.pieChart, 'Presupuestos', false, const BudgetsPage()),
          const AnimatedFab(),
          _buildNavItem(context, LucideIcons.barChart2, 'Análisis', false, const AnalysisPage()),
          _buildNavItem(context, LucideIcons.user, 'Perfil', true, null),
        ],
      ),
    );
  }

  Widget _buildNavItem(BuildContext context, IconData icon, String label, bool isActive, Widget? destination) {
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

