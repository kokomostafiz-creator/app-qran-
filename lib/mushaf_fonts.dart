import 'package:flutter/services.dart';

/// Loads the King Fahd Complex page fonts (mushaf-v2, QCF2001..QCF2604).
/// The glyph codes in assets/data/mushaf_layout.json match this version.
/// Files go in assets/fonts/mushaf_v2/ with the exact names QCF2001.ttf ... QCF2604.ttf.
class MushafFonts {
  MushafFonts._();

  static final Map<int, Future<void>> _loading = {};

  static String familyFor(int page) => 'QCF2${page.toString().padLeft(3, '0')}';

  static Future<void> ensure(int page) {
    return _loading.putIfAbsent(page, () async {
      final family = familyFor(page);
      final loader = FontLoader(family)
        ..addFont(rootBundle.load('assets/fonts/mushaf_v2/$family.ttf'));
      await loader.load();
    });
  }
}
