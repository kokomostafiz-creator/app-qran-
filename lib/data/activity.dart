import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Local activity log kept on the device: per-day counters for pages, listening seconds,
/// azkar reminders and tasbeeh taps. Stored as one JSON map: { "2026-12-07": {"pages": 3, ...} }.
class Activity {
  Activity._();

  static const _key = 'activity_log';
  static void Function()? onChanged;

  /// Writes are chained so that quick taps do not overwrite each other.
  static Future<void> _chain = Future.value();

  static String dayKey([DateTime? date]) {
    final d = date ?? DateTime.now();
    return '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  }

  static DateTime dayKeyDate([DateTime? date]) {
    final d = date ?? DateTime.now();
    return DateTime(d.year, d.month, d.day);
  }

  static Future<Map<String, Map<String, int>>> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_key);
      if (raw == null) return {};
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return decoded.map(
        (day, fields) => MapEntry(
          day,
          (fields as Map<String, dynamic>)
              .map((k, v) => MapEntry(k, (v as num).toInt())),
        ),
      );
    } catch (_) {
      return {};
    }
  }

  static Future<void> _add(String field, int amount) {
    if (amount <= 0) return Future.value();
    _chain = _chain.then((_) async {
      try {
        final log = await load();
        final day = log.putIfAbsent(dayKey(), () => {});
        day[field] = (day[field] ?? 0) + amount;
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_key, jsonEncode(log));
        onChanged?.call();
      } catch (_) {}
    });
    return _chain;
  }

  static Future<Map<String, Object?>> exportSyncState() async =>
      (await load()).map((day, fields) => MapEntry(day, fields));

  static Future<void> applySyncState(Map<String, dynamic> state) async {
    final merged = <String, Map<String, int>>{};
    for (final entry in state.entries) {
      final fields = entry.value;
      if (fields is! Map) continue;
      merged[entry.key] = {
        for (final field in fields.entries)
          if (field.value is num) field.key.toString(): (field.value as num).toInt(),
      };
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode(merged));
  }

  static Map<String, Object?> mergeSyncStates(
    Map<String, Object?> local,
    Map<String, dynamic> remote,
  ) {
    final merged = <String, Map<String, int>>{};
    void add(Map source, {required bool takeMax}) {
      for (final entry in source.entries) {
        if (entry.value is! Map) continue;
        final day = merged.putIfAbsent(entry.key.toString(), () => {});
        for (final field in (entry.value as Map).entries) {
          if (field.value is! num) continue;
          final key = field.key.toString();
          final value = (field.value as num).toInt();
          day[key] = takeMax
              ? (day[key] ?? 0) > value ? day[key]! : value
              : value;
        }
      }
    }

    add(remote, takeMax: true);
    add(local, takeMax: true);
    return merged.map((day, fields) => MapEntry(day, fields));
  }

  static Future<void> addPage() => _add('pages', 1);
  static Future<void> addKhatmaPage() => _add('khatma_pages', 1);
  static Future<void> addSeconds(int seconds) => _add('seconds', seconds);
  static Future<void> addAzkar(int count) => _add('azkar', count);
  static Future<void> addTasbeeh() => _add('tasbeeh', 1);
}
