import 'package:material_ui/material_ui.dart';

/// The icons a category can have. The keys are saved, so never rename them.
const Map<String, IconData> categoryIcons = {
  'label': Icons.label,
  'restaurant': Icons.restaurant,
  'coffee': Icons.local_cafe,
  'home': Icons.home,
  'bills': Icons.receipt_long,
  'power': Icons.bolt,
  'phone': Icons.smartphone,
  'bus': Icons.directions_bus,
  'car': Icons.directions_car,
  'bicycle': Icons.pedal_bike,
  'bag': Icons.shopping_bag,
  'clothes': Icons.checkroom,
  'heart': Icons.favorite,
  'medicine': Icons.medical_services,
  'sport': Icons.fitness_center,
  'game': Icons.sports_esports,
  'film': Icons.movie,
  'music': Icons.music_note,
  'flight': Icons.flight,
  'school': Icons.school,
  'book': Icons.menu_book,
  'work': Icons.work,
  'savings': Icons.savings,
  'gift': Icons.card_giftcard,
  'child': Icons.child_care,
  'pet': Icons.pets,
  'garden': Icons.yard,
  'tools': Icons.build,
};

IconData categoryIcon(String key) => categoryIcons[key] ?? Icons.label;
