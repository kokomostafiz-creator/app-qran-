import 'dart:convert';
import 'dart:isolate';

import 'package:flutter/services.dart';

class Verse {
  const Verse({required this.surah, required this.ayah, required this.text});

  final int surah;
  final int ayah;
  final String text;
}

class MushafPage {
  const MushafPage({required this.number, required this.verses, required this.glyphs});

  final int number;
  final List<Verse> verses;

  /// The page drawn with the King Fahd page font: one glyph string per ayah on this page.
  final String glyphs;
}

class Surah {
  const Surah({
    required this.id,
    required this.name,
    required this.transliteration,
    required this.verses,
    required this.type,
    required this.page,
  });

  final int id;
  final String name;
  final String transliteration;
  final int verses;
  final String type;
  final int page;
}

/// Loads the bundled Quran data once at startup.
class QuranRepository {
  QuranRepository._(this.pages, this.surahs);

  final List<MushafPage> pages;
  final List<Surah> surahs;

  static QuranRepository? _instance;
  static QuranRepository get instance => _instance!;

  static Future<void> load() async {
    if (_instance != null) return;

    final raw = await Future.wait([
      rootBundle.loadString('assets/data/mushaf.json'),
      rootBundle.loadString('assets/data/mushaf_glyphs.json'),
      rootBundle.loadString('assets/data/surahs.json'),
    ]);

    final parsed = await Isolate.run(() {
      final pagesJson = jsonDecode(raw[0]) as List;
      final glyphsJson = jsonDecode(raw[1]) as List;
      final surahsJson = jsonDecode(raw[2]) as List;

      final glyphsByPage = <int, String>{};
      for (final g in glyphsJson) {
        final m = g as Map<String, dynamic>;
        glyphsByPage[m['p'] as int] = (m['a'] as List).cast<String>().join(' ');
      }

      final pages = pagesJson.map((p) {
        final m = p as Map<String, dynamic>;
        final number = m['p'] as int;
        final verses = (m['v'] as List).map((v) {
          final vm = v as Map<String, dynamic>;
          return Verse(
            surah: vm['s'] as int,
            ayah: vm['a'] as int,
            text: vm['t'] as String,
          );
        }).toList();
        return MushafPage(
          number: number,
          verses: verses,
          glyphs: glyphsByPage[number] ?? '',
        );
      }).toList();

      final surahs = surahsJson.map((s) {
        final m = s as Map<String, dynamic>;
        return Surah(
          id: m['id'] as int,
          name: m['name'] as String,
          transliteration: m['transliteration'] as String,
          verses: m['verses'] as int,
          type: m['type'] as String,
          page: m['page'] as int,
        );
      }).toList();

      return (pages, surahs);
    });

    _instance = QuranRepository._(parsed.$1, parsed.$2);
  }
}
