import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../transactions/presentation/providers/transaction_provider.dart';
import '../../../transactions/domain/models/transaction_with_category.dart';
import '../../../home/presentation/pages/home_page.dart';
import '../../../budgets/presentation/pages/budgets_page.dart';
import '../../../profile/presentation/pages/profile_page.dart';
import '../../../../core/constants/category_icon_bank.dart';

class AnalysisPage extends ConsumerStatefulWidget {
  const AnalysisPage({super.key});

  @override
  ConsumerState<AnalysisPage> createState() => _AnalysisPageState();
}

class _AnalysisPageState extends ConsumerState<AnalysisPage> {
  int _selectedTab = 2; // 0=Día, 1=Semana, 2=Mes, 3=Año, 4=Personalizado
  final List<String> _tabs = ['Día', 'Semana', 'Mes', 'Año', 'Pers.'];
  
  late DateTime _startDate;
  late DateTime _endDate;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _startDate = DateTime(now.year, now.month, 1);
    _endDate = DateTime(now.year, now.month + 1, 0, 23, 59, 59);
    _updateRange();
  }

  Future<void> _pickCustomRange() async {
    final picked = await showDateRangePicker(
      context: context,
      initialDateRange: DateTimeRange(start: _startDate, end: _endDate),
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.dark(
              primary: AppColors.primary,
              onPrimary: Colors.black,
              surface: AppColors.surface,
              onSurface: AppColors.textBody,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        _startDate = picked.start;
        _endDate = DateTime(picked.end.year, picked.end.month, picked.end.day, 23, 59, 59);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final txAsync = ref.watch(transactionsInRangeProvider((start: _startDate, end: _endDate)));
    
    // Ant spending usually is monthly, we can keep it for the current month or make it range-based
    final now = DateTime.now();
    final antAsync = ref.watch(antSpendingProvider((month: now.month, year: now.year)));

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Top Bar
              Row(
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
                  const Spacer(),
                  Text(
                    'Análisis de Gastos',
                    style: GoogleFonts.inter(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textBody,
                    ),
                  ),
                  const Spacer(),
                  const SizedBox(width: 24), // Balance spacer
                ],
              ),
              const SizedBox(height: 24),

              // Tab Bar
              _buildTabBar(),
              const SizedBox(height: 16),

              // Range Details
              _buildRangeDetails(),
              const SizedBox(height: 24),

              // Main Total Card with Bar Chart
              _buildTotalCard(txAsync),
              const SizedBox(height: 16),

              // Ant Spending Alert
              _buildAntSpendingCard(antAsync),
              const SizedBox(height: 32),

              // Categories Section
              _buildCategoriesSection(txAsync),
              const SizedBox(height: 24),

              // Savings Tip Card
              _buildSavingsTipCard(),
              const SizedBox(height: 80),
            ],
          ),
        ),
      ),
      bottomNavigationBar: _buildBottomNav(context),
    );
  }

  Widget _buildRangeDetails() {
    String rangeText = "";
    if (_selectedTab == 0) {
      rangeText = "Hoy, ${_startDate.day}/${_startDate.month}";
    } else if (_selectedTab == 1) {
      rangeText = "Semana del ${_startDate.day}/${_startDate.month} al ${_endDate.day}/${_endDate.month}";
    } else if (_selectedTab == 2) {
      rangeText = _getMonthName(_startDate.month) + " ${_startDate.year}";
    } else if (_selectedTab == 3) {
      rangeText = "Año ${_startDate.year}";
    } else {
      rangeText = "${_startDate.day}/${_startDate.month} - ${_endDate.day}/${_endDate.month}";
    }

    return GestureDetector(
      onTap: _selectedTab == 4 ? _pickCustomRange : null,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
        decoration: BoxDecoration(
          color: _selectedTab == 4 ? AppColors.primary.withAlpha(20) : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          border: _selectedTab == 4 ? Border.all(color: AppColors.primary.withAlpha(50)) : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              _selectedTab == 4 ? LucideIcons.calendar : LucideIcons.info,
              size: 14,
              color: _selectedTab == 4 ? AppColors.primary : AppColors.textSubtitle,
            ),
            const SizedBox(width: 8),
            Text(
              rangeText,
              style: TextStyle(
                fontSize: 13,
                color: _selectedTab == 4 ? AppColors.primary : AppColors.textSubtitle,
                fontWeight: _selectedTab == 4 ? FontWeight.bold : FontWeight.normal,
              ),
            ),
            if (_selectedTab == 4) ...[
              const SizedBox(width: 4),
              const Icon(LucideIcons.chevronDown, size: 14, color: AppColors.primary),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildTabBar() {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: List.generate(_tabs.length, (index) {
          final isActive = _selectedTab == index;
          return Expanded(
            child: GestureDetector(
              onTap: () {
                setState(() {
                  _selectedTab = index;
                  _updateRange();
                });
                if (index == 4) {
                   _pickCustomRange();
                }
              },
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: isActive ? AppColors.surfaceLight : Colors.transparent,
                  borderRadius: BorderRadius.circular(10),
                  border: isActive
                    ? const Border(bottom: BorderSide(color: AppColors.primary, width: 2))
                    : null,
                ),
                alignment: Alignment.center,
                child: Text(
                  _tabs[index],
                  style: TextStyle(
                    fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
                    color: isActive ? AppColors.textBody : AppColors.textSubtitle,
                    fontSize: 13,
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  String _getMonthName(int month) {
    const months = [
      'Enero', 'Febrero', 'Marzo', 'Abril', 'Mayo', 'Junio',
      'Julio', 'Agosto', 'Septiembre', 'Octubre', 'Noviembre', 'Diciembre'
    ];
    return months[month - 1];
  }

  List<TransactionWithCategory> _filterTransactions(List<TransactionWithCategory> allTransactions) {
    return allTransactions; // Already filtered by provider
  }

  Widget _buildTotalCard(AsyncValue<List<TransactionWithCategory>> asyncTx) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
      ),
      child: asyncTx.when(
        data: (allTx) {
          final transactions = _filterTransactions(allTx);
          final totalSpent = transactions.where((t) => t.transaction.isExpense == true).fold(0.0, (sum, t) => sum + t.transaction.amount);

          List<Map<String, dynamic>> barData = _buildBarChartData(transactions);

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Gasto Total',
                    style: TextStyle(fontSize: 14, color: AppColors.textSubtitle),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withAlpha(30),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(LucideIcons.trendingDown, color: AppColors.primary, size: 14),
                        SizedBox(width: 4),
                        Text(
                          '- %',
                          style: TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                '\$${totalSpent.toStringAsFixed(0)}',
                style: const TextStyle(
                  fontSize: 36,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textBody,
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                height: 120,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: barData.map((bar) {
                    final double val = bar['value'] as double;
                    final bool hasData = val > 0;
                    return Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            Expanded(
                              child: Align(
                                alignment: Alignment.bottomCenter,
                                child: FractionallySizedBox(
                                  heightFactor: hasData ? val : 0.08,
                                  child: Container(
                                    decoration: BoxDecoration(
                                      color: hasData
                                          ? AppColors.primary.withAlpha(val > 0.8 ? 255 : 120)
                                          : AppColors.surfaceLight,
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              bar['label'] as String,
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textSubtitle,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator(color: AppColors.primary)),
        error: (e, _) => Text('Error loading data: $e', style: const TextStyle(color: Colors.redAccent)),
      ),
    );
  }

  void _updateRange() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    
    switch (_selectedTab) {
      case 0: // Día
        _startDate = today;
        _endDate = today.add(const Duration(hours: 23, minutes: 59, seconds: 59));
        break;
      case 1: // Semana
        _startDate = today.subtract(Duration(days: today.weekday - 1));
        _endDate = today.add(Duration(days: 7 - today.weekday)).add(const Duration(hours: 23, minutes: 59, seconds: 59));
        break;
      case 2: // Mes
        _startDate = DateTime(today.year, today.month, 1);
        _endDate = DateTime(today.year, today.month + 1, 0, 23, 59, 59);
        break;
      case 3: // Año
        _startDate = DateTime(today.year, 1, 1);
        _endDate = DateTime(today.year, 12, 31, 23, 59, 59);
        break;
      case 4: // Personalizado
        // Keep previous or default
        break;
    }
  }

  List<Map<String, dynamic>> _buildBarChartData(List<TransactionWithCategory> transactions) {
    final duration = _endDate.difference(_startDate);
    
    if (_selectedTab == 0) {
      // Día: 6 segments of 4 hours
      final Map<int, double> hourlySpends = {0:0, 4:0, 8:0, 12:0, 16:0, 20:0};
      for(var t in transactions) {
        if(t.transaction.isExpense == true) {
          int h = (t.transaction.date.hour ~/ 4) * 4;
          hourlySpends[h] = (hourlySpends[h] ?? 0.0) + t.transaction.amount;
        }
      }
      return _mapToData(hourlySpends, (k) => "${k}h");

    } else if (_selectedTab == 1 || (duration.inDays > 0 && duration.inDays <= 7)) {
      // Semana: 7 days
      final Map<int, double> dailySpends = {};
      for (int i = 0; i < 7; i++) {
        dailySpends[_startDate.add(Duration(days: i)).day] = 0.0;
      }
      for (var t in transactions) {
        if (t.transaction.isExpense == true && dailySpends.containsKey(t.transaction.date.day)) {
          dailySpends[t.transaction.date.day] = (dailySpends[t.transaction.date.day] ?? 0.0) + t.transaction.amount;
        }
      }
      return _mapToData(dailySpends, (k) => k.toString());

    } else if (_selectedTab == 2 || (duration.inDays > 7 && duration.inDays <= 31)) {
      // Mes: 4 weeks
      final Map<int, double> weeklySpends = {1:0.0, 2:0.0, 3:0.0, 4:0.0};
      for(var t in transactions) {
        if (t.transaction.isExpense == true) {
          int week = ((t.transaction.date.day - 1) ~/ 7) + 1;
          if(week > 4) week = 4;
          weeklySpends[week] = (weeklySpends[week] ?? 0.0) + t.transaction.amount;
        }
      }
      return _mapToData(weeklySpends, (k) => "S$k");

    } else if (_selectedTab == 3 || duration.inDays > 31) {
      // Año or Long Range: 12 months or similar
      final Map<int, double> monthlySpends = {};
      for(int i=1; i<=12; i++) monthlySpends[i] = 0.0;
      
      for(var t in transactions) {
        if(t.transaction.isExpense == true) {
          monthlySpends[t.transaction.date.month] = (monthlySpends[t.transaction.date.month] ?? 0.0) + t.transaction.amount;
        }
      }
      return _mapToData(monthlySpends, (k) => _getMonthShortName(k));
    }
    
    return [];
  }

  List<Map<String, dynamic>> _mapToData(Map<int, double> spends, String Function(int) labelFunc) {
    double maxSpend = spends.values.fold(0.0, (m, v) => v > m ? v : m);
    if (maxSpend == 0) maxSpend = 1;

    return spends.entries.map((e) {
      return {
        'label': labelFunc(e.key),
        'value': (e.value / maxSpend).clamp(0.0, 1.0)
      };
    }).toList();
  }

  String _getMonthShortName(int month) {
    const names = ['Ene', 'Feb', 'Mar', 'Abr', 'May', 'Jun', 'Jul', 'Ago', 'Sep', 'Oct', 'Nov', 'Dic'];
    return names[month - 1];
  }

  Widget _buildAntSpendingCard(AsyncValue<List<TransactionWithCategory>> asyncAnt) {
    return asyncAnt.when(
      data: (ants) {
        final totalAntSpent = ants.where((t) => t.transaction.isExpense == true).fold(0.0, (sum, t) => sum + t.transaction.amount);
        
        if (totalAntSpent == 0) return const SizedBox.shrink();

        return Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [
                Color(0xFF1A3A2A),
                Color(0xFF0D2818),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(24),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.primary.withAlpha(30),
                  shape: BoxShape.circle,
                ),
                child: const Text('🐜', style: TextStyle(fontSize: 24)),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '¡Gastos Hormiga Detectados!',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                        color: AppColors.textBody,
                      ),
                    ),
                    const SizedBox(height: 4),
                    RichText(
                      text: TextSpan(
                        style: const TextStyle(fontSize: 13, color: AppColors.textSubtitle, fontFamily: 'Inter'),
                        children: [
                          const TextSpan(text: 'Has gastado '),
                          TextSpan(
                            text: '\$${totalAntSpent.toStringAsFixed(0)}',
                            style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold),
                          ),
                          const TextSpan(text: ' en pequeñas\ncompras este mes.'),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: const [
                        Text(
                          'Ver detalles',
                          style: TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                        SizedBox(width: 4),
                        Icon(LucideIcons.arrowRight, color: AppColors.primary, size: 16),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
      loading: () => const SizedBox.shrink(),
      error: (_, _) => const SizedBox.shrink(),
    );
  }

  Widget _buildCategoriesSection(AsyncValue<List<TransactionWithCategory>> asyncTx) {
    return asyncTx.when(
      data: (allTx) {
        final transactions = _filterTransactions(allTx);
        
        final Map<String, ({double amount, Color color, String iconName})> groupData = {};
        for(var t in transactions) {
          if (t.transaction.isExpense == true) {
            final groupName = t.group?.name ?? 'Otros';
            final color = t.group != null 
                ? hexToColor(t.group!.colorHex) 
                : AppColors.primary;
            final iconName = t.group?.iconName ?? 'tag';
            
            final existing = groupData[groupName] ?? (amount: 0.0, color: color, iconName: iconName);
            groupData[groupName] = (
              amount: existing.amount + t.transaction.amount,
              color: color,
              iconName: iconName
            );
          }
        }

        if (groupData.isEmpty) {
          return const SizedBox.shrink();
        }

        final sortedGroups = groupData.entries.toList()..sort((a,b) => b.value.amount.compareTo(a.value.amount));
        final topGroups = sortedGroups.take(4).toList(); 
        
        final double maxGroupSpent = topGroups.first.value.amount;

        return Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Top Categorías',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                    color: AppColors.textBody,
                  ),
                ),
                GestureDetector(
                  child: const Text(
                    'Ver todo',
                    style: TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            GridView.builder(
              physics: const NeverScrollableScrollPhysics(),
              shrinkWrap: true,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 1.15,
              ),
              itemCount: topGroups.length,
              itemBuilder: (context, index) {
                final entry = topGroups[index];
                final percent = maxGroupSpent > 0 ? ((entry.value.amount / maxGroupSpent) * 100).toInt() : 0;
                
                return _buildCategoryCard(
                  name: entry.key,
                  icon: getIconData(entry.value.iconName),
                  spent: entry.value.amount,
                  percent: percent,
                  color: entry.value.color,
                );
              },
            ),
          ],
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (_, _) => const SizedBox.shrink(),
    );
  }

  Widget _buildCategoryCard({
    required String name,
    required IconData icon,
    required double spent,
    required int percent,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color.withAlpha(30),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: color, size: 18),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                        color: AppColors.textBody,
                      ),
                      overflow: TextOverflow.ellipsis,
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
                height: 6,
                decoration: BoxDecoration(
                  color: AppColors.surfaceLight,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
              FractionallySizedBox(
                widthFactor: (percent / 100).clamp(0.0, 1.0),
                child: Container(
                  height: 6,
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
            ],
          ),
          const Spacer(),
          Text(
            '\$${spent.toStringAsFixed(0)}',
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: AppColors.textBody),
          ),
        ],
      ),
    );
  }

  Widget _buildSavingsTipCard() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFF1E3A2F),
            Color(0xFF152E23),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: const [
                Text(
                  'Ahorra más este mes',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                    color: AppColors.textBody,
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  'Configura un límite de gastos y\nrecibe alertas a tiempo.',
                  style: TextStyle(
                    fontSize: 13,
                    color: AppColors.textSubtitle,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.primary.withAlpha(20),
              shape: BoxShape.circle,
            ),
            child: const Text('🐷', style: TextStyle(fontSize: 36)),
          ),
        ],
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
          _buildNavItem(context, LucideIcons.barChart2, 'Análisis', true, null),
          _buildNavItem(context, LucideIcons.user, 'Perfil', false, const ProfilePage()),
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


