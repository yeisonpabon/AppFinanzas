import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';

/// Map of icon name keys → IconData (used to store icons in DB as strings)
final Map<String, IconData> kIconBank = {
  'home': LucideIcons.home,
  'utensils': LucideIcons.utensils,
  'activity': LucideIcons.activity,
  'bus': LucideIcons.bus,
  'car': LucideIcons.car,
  'gamepad': LucideIcons.gamepad2,
  'shopping': LucideIcons.shoppingBag,
  'receipt': LucideIcons.receipt,
  'gift': LucideIcons.gift,
  'graduation': LucideIcons.graduationCap,
  'plane': LucideIcons.plane,
  'smile': LucideIcons.smile,
  'banknote': LucideIcons.banknote,
  'tag': LucideIcons.tag,
  'trending_up': LucideIcons.trendingUp,
  'trending_down': LucideIcons.trendingDown,
  'coffee': LucideIcons.coffee,
  'heart': LucideIcons.heart,
  'star': LucideIcons.star,
  'music': LucideIcons.music,
  'book': LucideIcons.book,
  'briefcase': LucideIcons.briefcase,
  'dumbbell': LucideIcons.dumbbell,
  'film': LucideIcons.film,
  'laptop': LucideIcons.laptop,
  'phone': LucideIcons.phone,
  'pizza': LucideIcons.pizza,
  'shirt': LucideIcons.shirt,
  'tool': LucideIcons.settings,
  'wallet': LucideIcons.wallet,
  'zap': LucideIcons.zap,
  'more': LucideIcons.moreHorizontal,
};

/// Utility function to get the IconData from an icon name
IconData getIconData(String iconName) {
  return kIconBank[iconName] ?? LucideIcons.tag;
}

/// Curated color palette for categories
const List<Color> kCategoryPalette = [
  Color(0xFF00FF87), // primary green
  Color(0xFF00BCD4), // cyan
  Color(0xFFB388FF), // purple
  Color(0xFFFF5252), // red
  Color(0xFFFFC107), // amber
  Color(0xFFFF9800), // orange
  Color(0xFF4CAF50), // green
  Color(0xFF2196F3), // blue
  Color(0xFFE91E63), // pink
  Color(0xFF9C27B0), // deep purple
  Color(0xFF009688), // teal
  Color(0xFFFF6B35), // coral
  Color(0xFF64B5F6), // light blue
  Color(0xFFA5D6A7), // light green
  Color(0xFFFFCC80), // light orange
  Color(0xFFCE93D8), // light purple
];

/// Default hierarchical categories to seed on first launch
final List<({String name, String iconName, String colorHex, String type, List<String> subcats})>
    kDefaultHierarchicalCategories = [
  // --- EXPENSES ---
  (
    name: 'Alimentos',
    iconName: 'utensils',
    colorHex: '#00FF87',
    type: 'expense',
    subcats: ['Supermercado', 'Restaurante', 'Cafetería', 'Snacks']
  ),
  (
    name: 'Hogar',
    iconName: 'home',
    colorHex: '#4CAF50',
    type: 'expense',
    subcats: ['Alquiler', 'Servicios', 'Mantenimiento', 'Muebles']
  ),
  (
    name: 'Transporte',
    iconName: 'bus',
    colorHex: '#B388FF',
    type: 'expense',
    subcats: ['Gasolina', 'Transporte público', 'Uber/Taxi', 'Seguro']
  ),
  (
    name: 'Ocio',
    iconName: 'gamepad',
    colorHex: '#FF5252',
    type: 'expense',
    subcats: ['Cine', 'Suscripciones', 'Juegos', 'Eventos']
  ),
  (
    name: 'Salud',
    iconName: 'activity',
    colorHex: '#00BCD4',
    type: 'expense',
    subcats: ['Farmacia', 'Médico', 'Gimnasio', 'Seguro médico']
  ),
  (
    name: 'Educación',
    iconName: 'graduation',
    colorHex: '#9C27B0',
    type: 'expense',
    subcats: ['Cursos', 'Libros', 'Matrícula', 'Materiales']
  ),

  // --- INCOME ---
  (
    name: 'Salario',
    iconName: 'banknote',
    colorHex: '#00FF87',
    type: 'income',
    subcats: ['Sueldo base', 'Bono', 'Hora extra']
  ),
  (
    name: 'Freelance',
    iconName: 'briefcase',
    colorHex: '#00BCD4',
    type: 'income',
    subcats: ['Proyecto A', 'Proyecto B', 'Consultoría']
  ),
  (
    name: 'Inversiones',
    iconName: 'trending_up',
    colorHex: '#B388FF',
    type: 'income',
    subcats: ['Dividendos', 'Intereses', 'Venta activos']
  ),
];

/// Parse stored hex string (#RRGGBB or #AARRGGBB) → Color
Color hexToColor(String hex) {
  final buffer = StringBuffer();
  if (hex.length == 7) {
    buffer.write('ff');
    buffer.write(hex.replaceFirst('#', ''));
  } else if (hex.length == 9) {
    buffer.write(hex.replaceFirst('#', ''));
  } else {
    return const Color(0xFF00FF87);
  }
  return Color(int.parse(buffer.toString(), radix: 16));
}

/// Color → hex string (#AARRGGBB)
String colorToHex(Color color) {
  return '#${color.toARGB32().toRadixString(16).padLeft(8, '0')}';
}

