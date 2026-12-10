import 'package:shared_preferences/shared_preferences.dart';

import 'activity.dart';

/// A single local khatma plan. Pages count once, after being visible for 5 seconds.
class Khatma {
  Khatma._();

  static const _activeKey = 'khatma_active';
  static const _startKey = 'khatma_start_date';
  static const _targetKey = 'khatma_target_date';
  static const _pagesKey = 'khatma_read_pages';
  static const _updatedKey = 'khatma_updated_at';
  static const pageCount = 604;
  static void Function()? onChanged;

  static Future<bool> isActive() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_activeKey) ?? false;
  }

  static Future<KhatmaPlan?> load() async {
    final prefs = await SharedPreferences.getInstance();
    if (!(prefs.getBool(_activeKey) ?? false)) return null;
    final start = DateTime.tryParse(prefs.getString(_startKey) ?? '');
    final target = DateTime.tryParse(prefs.getString(_targetKey) ?? '');
    if (start == null || target == null) return null;
    final pages = (prefs.getStringList(_pagesKey) ?? const <String>[])
        .map(int.tryParse)
        .whereType<int>()
        .where((page) => page >= 1 && page <= pageCount)
        .toSet();
    return KhatmaPlan(startDate: start, targetDate: target, readPages: pages);
  }

  static Future<Map<String, Object?>> exportSyncState() async {
    final prefs = await SharedPreferences.getInstance();
    return {
      'active': prefs.getBool(_activeKey) ?? false,
      'startDate': prefs.getString(_startKey),
      'targetDate': prefs.getString(_targetKey),
      'readPages': (prefs.getStringList(_pagesKey) ?? const <String>[])
          .map(int.tryParse)
          .whereType<int>()
          .where((page) => page >= 1 && page <= pageCount)
          .toList(),
      'updatedAt': prefs.getInt(_updatedKey) ?? 0,
    };
  }

  static Future<void> applySyncState(Map<String, dynamic> state) async {
    final prefs = await SharedPreferences.getInstance();
    if (state['active'] is bool) {
      await prefs.setBool(_activeKey, state['active'] as bool);
    }
    if (state['startDate'] is String) {
      await prefs.setString(_startKey, state['startDate'] as String);
    }
    if (state['targetDate'] is String) {
      await prefs.setString(_targetKey, state['targetDate'] as String);
    }
    final pages = state['readPages'];
    if (pages is List) {
      final safePages = pages
          .whereType<num>()
          .map((page) => page.toInt())
          .where((page) => page >= 1 && page <= pageCount)
          .toSet()
          .toList()
        ..sort();
      await prefs.setStringList(_pagesKey, safePages.map((page) => '$page').toList());
    }
    final updatedAt = state['updatedAt'];
    if (updatedAt is num) await prefs.setInt(_updatedKey, updatedAt.toInt());
  }

  static Future<void> start(DateTime targetDate) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_startKey, _day(Activity.dayKeyDate()));
    await prefs.setString(_targetKey, _day(targetDate));
    await prefs.setStringList(_pagesKey, <String>[]);
    await prefs.setBool(_activeKey, true);
    await _markChanged(prefs);
  }

  static Future<void> _markChanged(SharedPreferences prefs) async {
    await prefs.setInt(_updatedKey, DateTime.now().millisecondsSinceEpoch);
    onChanged?.call();
  }

  static Future<bool> recordPage(int page) async {
    if (page < 1 || page > pageCount) return false;
    final prefs = await SharedPreferences.getInstance();
    if (!(prefs.getBool(_activeKey) ?? false)) return false;
    final pages = (prefs.getStringList(_pagesKey) ?? const <String>[]).toSet();
    if (!pages.add('$page')) return false;
    await prefs.setStringList(_pagesKey, pages.toList()..sort(_pageSort));
    await _markChanged(prefs);
    await Activity.addKhatmaPage();
    return true;
  }

  static Future<void> updateTarget(DateTime targetDate) async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool(_activeKey) ?? false) {
      await prefs.setString(_targetKey, _day(targetDate));
      await _markChanged(prefs);
    }
  }

  static int _pageSort(String a, String b) =>
      int.parse(a).compareTo(int.parse(b));

  static Future<void> finish() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_activeKey, false);
    await _markChanged(prefs);
  }

  static Future<void> restart(DateTime targetDate) => start(targetDate);

  static String _day(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
}

class KhatmaPlan {
  const KhatmaPlan({
    required this.startDate,
    required this.targetDate,
    required this.readPages,
  });

  final DateTime startDate;
  final DateTime targetDate;
  final Set<int> readPages;

  int get remainingPages => Khatma.pageCount - readPages.length;

  int pagesPerDay(DateTime now) {
    if (remainingPages <= 0) return 0;
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(targetDate.year, targetDate.month, targetDate.day);
    final days = target.difference(today).inDays + 1;
    if (days <= 0) return remainingPages;
    return (remainingPages / days).ceil();
  }

  double get progress => readPages.length / Khatma.pageCount;
}
