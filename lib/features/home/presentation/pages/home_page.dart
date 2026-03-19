import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../../../transactions/presentation/widgets/new_transaction_sheet.dart';
import '../../../budgets/presentation/pages/budgets_page.dart';
import '../../../analysis/presentation/pages/analysis_page.dart';
import '../../../profile/presentation/pages/profile_page.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/database/app_database.dart';
import '../../../transactions/presentation/providers/transaction_provider.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../providers/streak_provider.dart';
import '../../../../core/constants/category_icon_bank.dart';
import '../../../transactions/domain/models/transaction_with_category.dart';
import '../../../transactions/presentation/pages/transaction_history_page.dart';
import '../../../transactions/presentation/widgets/transaction_detail_sheet.dart';

class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authProvider);
    final transactionsAsync = ref.watch(transactionsProvider);
    final streakAsync = authState.user != null
        ? ref.watch(userStreakProvider(authState.user!.id))
        : const AsyncValue<Streak?>.data(null);

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Bienvenido de nuevo',
                        style: TextStyle(
                          fontSize: 14,
                          color: AppColors.textSubtitle,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        authState.user?.email?.split('@')[0] ?? 'Usuario',
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textBody,
                        ),
                      ),
                    ],
                  ),
                  streakAsync.when(
                    data: (streak) =>
                        _buildStreakBadge(streak?.currentStreak ?? 0),
                    loading: () => const SizedBox.shrink(),
                    error: (_, _) => const SizedBox.shrink(),
                  ),
                ],
              ),
              const SizedBox(height: 32),
              _buildBalanceCard(transactionsAsync),
              const SizedBox(height: 24),
              _buildGamificationCard(),
              const SizedBox(height: 32),
              _buildTransactionsHeader(context),
              const SizedBox(height: 16),
              transactionsAsync.when(
                data: (transactions) => Column(
                  children: transactions
                      .take(5)
                      .map((tx) => _buildTransactionItem(context, tx))
                      .toList(),
                ),
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (err, _) => Text('Error: $err'),
              ),
              const SizedBox(height: 80),
            ],
          ),
        ),
      ),
      bottomNavigationBar: _buildBottomNav(context),
    );
  }

  Widget _buildStreakBadge(int streakDays) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFF2A1C12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFF4A2B12)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(LucideIcons.flame, color: Color(0xFFFF6B00), size: 16),
          const SizedBox(width: 6),
          Text(
            '$streakDays',
            style: const TextStyle(
              color: Color(0xFFFF6B00),
              fontWeight: FontWeight.bold,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBalanceCard(AsyncValue<List<TransactionWithCategory>> transactionsAsync) {
    return transactionsAsync.when(
      data: (transactions) {
        final totalIncome = transactions
            .where((t) => t.transaction.isExpense == false)
            .fold(0.0, (sum, t) => sum + t.transaction.amount);
        final totalExpense = transactions
            .where((t) => t.transaction.isExpense == true)
            .fold(0.0, (sum, t) => sum + t.transaction.amount);
        final balance = totalIncome - totalExpense;

        // Group expenses by category group
        final Map<String, ({double amount, Color color})> groupData = {};
        for (final t in transactions) {
          if (t.transaction.isExpense == true) {
            final groupName = t.group?.name ?? 'Otros';
            final color = t.group != null 
                ? hexToColor(t.group!.colorHex) 
                : AppColors.primary;
            
            final existing = groupData[groupName] ?? (amount: 0.0, color: color);
            groupData[groupName] = (
              amount: existing.amount + t.transaction.amount,
              color: color
            );
          }
        }

        // Build arc segments list (sorted by amount desc)
        final sortedGroups = groupData.entries.toList()
          ..sort((a, b) => b.value.amount.compareTo(a.value.amount));

        final List<({String name, double amount, Color color})> segments = [];
        for (final entry in sortedGroups) {
          segments.add((
            name: entry.key,
            amount: entry.value.amount,
            color: entry.value.color,
          ));
        }

        return Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(32),
          ),
          child: Column(
            children: [
              SizedBox(
                height: 200,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox(
                      width: 170,
                      height: 170,
                      child: CustomPaint(
                        painter: _MultiArcPainter(
                          segments: segments,
                          totalIncome: totalIncome,
                          totalExpense: totalExpense,
                          trackColor: AppColors.surfaceLight,
                        ),
                      ),
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Balance Total',
                          style: TextStyle(
                            fontSize: 13,
                            color: AppColors.textSubtitle,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '\$${balance.toStringAsFixed(0)}',
                          style: const TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textBody,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // Category legend
              if (segments.isNotEmpty) ...
                [
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 12,
                    runSpacing: 8,
                    alignment: WrapAlignment.center,
                    children: segments.take(6).map((seg) {
                      final pct = totalExpense > 0
                          ? ((seg.amount / totalExpense) * 100).round()
                          : 0;
                      return Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 10,
                            height: 10,
                            decoration: BoxDecoration(
                              color: seg.color,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 5),
                          Text(
                            '${seg.name} $pct%',
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.textSubtitle,
                            ),
                          ),
                        ],
                      );
                    }).toList(),
                  ),
                ],

              const SizedBox(height: 16),
              Row(
                children: [
                  _buildStatItem(
                    'INGRESOS',
                    totalIncome,
                    AppColors.income,
                    LucideIcons.arrowDown,
                  ),
                  const SizedBox(width: 16),
                  _buildStatItem(
                    'GASTOS',
                    totalExpense,
                    AppColors.textBody,
                    LucideIcons.arrowUp,
                  ),
                ],
              ),
            ],
          ),
        );
      },
      loading: () => Container(
        padding: const EdgeInsets.all(40),
        child: const Center(
          child: Column(
            children: [
              CircularProgressIndicator(color: AppColors.primary),
              SizedBox(height: 16),
              Text(
                'Cargando datos...',
                style: TextStyle(color: AppColors.textSubtitle),
              ),
            ],
          ),
        ),
      ),
      error: (error, _) => Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.red.withAlpha(20),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          children: [
            const Icon(LucideIcons.alertTriangle, color: Colors.redAccent),
            const SizedBox(height: 8),
            Text(
              'Error al cargar: $error',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.redAccent, fontSize: 13),
            ),
            const SizedBox(height: 8),
            const Text(
              'Tip: Si estás en Web, asegúrate de tener sqlite3.wasm o prueba corriendo la app en Windows/Android.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textSubtitle, fontSize: 11),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatItem(
    String label,
    double amount,
    Color color,
    IconData icon,
  ) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: AppColors.surfaceLight,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, color: color, size: 16),
                const SizedBox(width: 4),
                Text(
                  label,
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: color,
                    letterSpacing: 1,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              '\$${amount.toStringAsFixed(0)}',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppColors.textBody,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTransactionsHeader(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        const Text(
          'Transacciones Recientes',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: AppColors.textBody,
          ),
        ),
        GestureDetector(
          onTap: () => Navigator.push(
            context,
            PageRouteBuilder(
              pageBuilder: (context, a1, a2) =>
                  const TransactionHistoryPage(),
              transitionsBuilder: (context, a1, a2, child) =>
                  SlideTransition(
                    position: Tween<Offset>(
                      begin: const Offset(1.0, 0.0),
                      end: Offset.zero,
                    ).animate(a1),
                    child: child,
                  ),
            ),
          ),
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
    );
  }

  Widget _buildTransactionItem(BuildContext context, TransactionWithCategory tx) {
    final color = tx.group != null 
        ? hexToColor(tx.group!.colorHex) 
        : AppColors.primary;
    final iconName = tx.group?.iconName ?? 'tag';
    // Use the group name as the primary title
    final title = tx.group?.name ?? tx.transaction.title;
    final subtitle = '${tx.category?.name ?? 'General'} • ${tx.transaction.date.day}/${tx.transaction.date.month}';

    return GestureDetector(
      onTap: () => showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => TransactionDetailSheet(tx: tx),
      ),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: color.withAlpha(40),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(
                getIconData(iconName),
                color: color,
                size: 24,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: AppColors.textBody,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textSubtitle,
                    ),
                  ),
                ],
              ),
            ),
            Text(
              '${tx.transaction.isExpense == true ? '-' : '+'}\$${tx.transaction.amount.toStringAsFixed(2)}',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 16,
                color: tx.transaction.isExpense == true ? AppColors.textBody : AppColors.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }



  Widget _buildBottomNav(BuildContext context) {
    return Container(
      padding: const EdgeInsets.only(top: 12, bottom: 24),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.inputBorder, width: 1)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _buildNavItem(context, LucideIcons.home, 'Inicio', true, null),
          _buildNavItem(
            context,
            LucideIcons.pieChart,
            'Presupuestos',
            false,
            const BudgetsPage(),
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
    );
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

  Widget _buildGamificationCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.inputBorder),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: const BoxDecoration(
              color: Color(0xFF2C1E3A),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              LucideIcons.trophy,
              color: Color(0xFFB388FF),
              size: 24,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '¡Felicidades!',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: AppColors.textBody,
                  ),
                ),
                const SizedBox(height: 4),
                RichText(
                  text: const TextSpan(
                    style: TextStyle(
                      color: AppColors.textSubtitle,
                      fontSize: 13,
                      height: 1.4,
                      fontFamily: 'Inter',
                    ),
                    children: [
                      TextSpan(text: 'Este mes gastaste '),
                      TextSpan(
                        text: '20% menos',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: AppColors.textBody,
                        ),
                      ),
                      TextSpan(text: ' en ocio.'),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Container(
            padding: const EdgeInsets.all(8),
            decoration: const BoxDecoration(
              color: AppColors.surfaceLight,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              LucideIcons.chevronRight,
              color: AppColors.textBody,
              size: 18,
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Multi-arc painter for the home balance ring chart
// ---------------------------------------------------------------------------

class _MultiArcPainter extends CustomPainter {
  final List<({String name, double amount, Color color})> segments;
  final double totalIncome;
  final double totalExpense;
  final Color trackColor;

  _MultiArcPainter({
    required this.segments,
    required this.totalIncome,
    required this.totalExpense,
    required this.trackColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width / 2) - 10;
    const strokeWidth = 14.0;
    const startAngle = -1.5707963; // -90 degrees (top)

    // 1. Draw full background track
    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, radius, trackPaint);

    if (totalIncome <= 0) return;

    // 2. Draw income arc as a dimmed green background
    final incomePaint = Paint()
      ..color = const Color(0xFF00FF87).withAlpha(55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.butt;

    final rect = Rect.fromCircle(center: center, radius: radius);
    canvas.drawArc(rect, startAngle, 6.2831853, false, incomePaint);

    if (totalExpense <= 0 || segments.isEmpty) return;

    // 3. Draw each expense category as a colored arc segment
    final expenseFraction = (totalExpense / totalIncome).clamp(0.0, 1.0);
    final totalSweep = 6.2831853 * expenseFraction;
    const gap = 0.025;

    double currentAngle = startAngle;
    for (int i = 0; i < segments.length; i++) {
      final seg = segments[i];
      final segFraction = seg.amount / totalExpense;
      final segSweep = (totalSweep * segFraction) - (segments.length > 1 ? gap : 0);
      if (segSweep <= 0) continue;

      final paint = Paint()
        ..color = seg.color
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.butt;

      canvas.drawArc(rect, currentAngle, segSweep, false, paint);
      currentAngle += segSweep + (segments.length > 1 ? gap : 0);
    }
  }

  @override
  bool shouldRepaint(_MultiArcPainter oldDelegate) {
    return oldDelegate.totalIncome != totalIncome ||
        oldDelegate.totalExpense != totalExpense;
  }
}

// ---------------------------------------------------------------------------

class AnimatedFab extends StatefulWidget {
  const AnimatedFab({super.key});

  @override
  State<AnimatedFab> createState() => _AnimatedFabState();
}

class _AnimatedFabState extends State<AnimatedFab>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 100),
    );
    _scaleAnimation = Tween<double>(
      begin: 1.0,
      end: 0.85,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => _controller.forward(),
      onTapUp: (_) {
        _controller.reverse();
        showModalBottomSheet(
          context: context,
          isScrollControlled: true,
          backgroundColor: Colors.transparent,
          builder: (context) => const NewTransactionSheet(),
        );
      },
      onTapCancel: () => _controller.reverse(),
      child: ScaleTransition(
        scale: _scaleAnimation,
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 16),
          height: 56,
          width: 56,
          decoration: BoxDecoration(
            color: AppColors.primary,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: AppColors.primary.withAlpha(100),
                blurRadius: 15,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: const Icon(
            LucideIcons.plus,
            color: AppColors.background,
            size: 32,
          ),
        ),
      ),
    );
  }
}
