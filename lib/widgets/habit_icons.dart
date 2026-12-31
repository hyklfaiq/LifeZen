import 'package:flutter/material.dart';

const habitIcons = <String, IconData>{
  'check': Icons.check_circle_outline,
  'water': Icons.water_drop_outlined,
  'exercise': Icons.directions_run_outlined,
  'read': Icons.menu_book_outlined,
  'pray': Icons.mosque_outlined,
  'sleep': Icons.bedtime_outlined,
  'food': Icons.restaurant_outlined,
  'calm': Icons.self_improvement_outlined,
};

IconData habitIcon(String key) => habitIcons[key] ?? Icons.check_circle_outline;
