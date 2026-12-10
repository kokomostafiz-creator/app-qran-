import 'dart:convert';

import 'package:flutter/services.dart';

/// One of the 15 lines of a Madani mushaf page.
/// type: 'a' = ayah words (glyph text), 's' = surah header, 'b' = bismillah.
class LayoutLine {
  const LayoutLine({
    required this.number,
    required this.type,
    this.text = '',
    this.surah,
    this.centered = false,
  });

  final int number;
  final String type;
  final String text;
  final int? surah;
  final bool centered;
}

/// Line-by-line layout of all 604 pages (from the qpc 15-line layout data).
/// Loaded once from assets/data/mushaf_layout.json.
class MushafLayout {
  MushafLayout._(this._pages);

  final Map<int, List<LayoutLine>> _pages;

  static MushafLayout? _instance;

  static Future<MushafLayout> load() async {
    final existing = _instance;
    if (existing != null) return existing;

    final raw = await rootBundle.loadString('assets/data/mushaf_layout.json');
    final list = json.decode(raw) as List<dynamic>;
    final pages = <int, List<LayoutLine>>{};
    for (final entry in list) {
      final map = entry as Map<String, dynamic>;
      final lines = (map['l'] as List<dynamic>).map((r) {
        final row = r as Map<String, dynamic>;
        return LayoutLine(
          number: row['n'] as int,
          type: row['t'] as String,
          text: (row['x'] ?? '') as String,
          surah: row['sn'] as int?,
          centered: row['c'] == 1,
        );
      }).toList();
      pages[map['p'] as int] = lines;
    }
    return _instance = MushafLayout._(pages);
  }

  List<LayoutLine> linesFor(int page) => _pages[page] ?? const [];
}
