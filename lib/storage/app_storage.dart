import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Local persistence. Keys and formats must stay readable by newer versions:
/// this is the only copy of the user's data.
class AppStorage {
  const AppStorage._();

  static const tasks = 'tasks';
  static const exams = 'exams';
  static const habits = 'habits';
  static const sleepRecords = 'sleep_records';
  static const expenses = 'expenses';
  static const savingsGoals = 'savings_goals';
  static const schedule = 'schedule';
  static const monthlyBudgets = 'monthly_budgets';
  static const categoryBudgets = 'category_budgets';

  static const _legacyDarkKey = 'theme_mode';
  static const _themeKey = 'theme_choice';
  static const _firstDayKey = 'first_day_of_week';
  static const _sleepGoalKey = 'sleep_goal';
  static const _zoomKey = 'schedule_zoom';

  static Future<SharedPreferences> get _prefs =>
      SharedPreferences.getInstance();

  // ---------------------------------------------------------------- Lists

  /// Loads a saved list. Entries that cannot be read are skipped, and the
  /// original text is kept under `<key>_unreadable` so it can be recovered.
  static Future<List<T>> loadList<T>(
    String key,
    T Function(Map<String, dynamic>) read,
  ) async {
    final prefs = await _prefs;
    final raw = prefs.getString(key);
    if (raw == null || raw.isEmpty) return [];

    final result = <T>[];
    var damaged = false;
    try {
      for (final item in jsonDecode(raw) as List) {
        try {
          result.add(read(Map<String, dynamic>.from(item as Map)));
        } catch (e) {
          damaged = true;
          debugPrint('Skipped an unreadable entry in $key: $e');
        }
      }
    } catch (e) {
      damaged = true;
      debugPrint('Could not read $key: $e');
    }
    if (damaged) await prefs.setString('${key}_unreadable', raw);
    return result;
  }

  static Future<void> saveList(
    String key,
    Iterable<Map<String, dynamic>> items,
  ) async {
    await (await _prefs).setString(key, jsonEncode(items.toList()));
  }

  // -------------------------------------------------------------- Amounts

  /// Loads a name → amount map, e.g. `{"2026-10": 1200.0}`.
  static Future<Map<String, double>> loadAmounts(String key) async {
    final prefs = await _prefs;
    final raw = prefs.getString(key);
    if (raw == null || raw.isEmpty) return {};
    try {
      return {
        for (final entry in (jsonDecode(raw) as Map<String, dynamic>).entries)
          if (entry.value case final num amount when amount.isFinite)
            entry.key: amount.toDouble(),
      };
    } catch (e) {
      debugPrint('Could not read $key: $e');
      await prefs.setString('${key}_unreadable', raw);
      return {};
    }
  }

  static Future<void> saveAmounts(String key, Map<String, double> map) async {
    await (await _prefs).setString(key, jsonEncode(map));
  }

  // ------------------------------------------------------------- Settings

  /// 'system', 'light' or 'dark'. Falls back to the old on/off setting.
  static Future<String> loadTheme() async {
    final prefs = await _prefs;
    return prefs.getString(_themeKey) ??
        ((prefs.getBool(_legacyDarkKey) ?? false) ? 'dark' : 'light');
  }

  static Future<void> saveTheme(String theme) async =>
      (await _prefs).setString(_themeKey, theme);

  static Future<int> loadSleepGoal() async =>
      (await _prefs).getInt(_sleepGoalKey) ?? 8;

  static Future<void> saveSleepGoal(int hours) async =>
      (await _prefs).setInt(_sleepGoalKey, hours);

  static Future<int> loadFirstDayOfWeek() async =>
      (await _prefs).getInt(_firstDayKey) ?? DateTime.monday;

  static Future<void> saveFirstDayOfWeek(int day) async =>
      (await _prefs).setInt(_firstDayKey, day);

  static Future<bool> loadScheduleZoom() async =>
      (await _prefs).getBool(_zoomKey) ?? false;

  static Future<void> saveScheduleZoom(bool zoom) async =>
      (await _prefs).setBool(_zoomKey, zoom);
}
