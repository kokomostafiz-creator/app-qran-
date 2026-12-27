import 'dart:collection';
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

/// Loads the King Fahd Complex page fonts (mushaf-v2, QCF2001..QCF2604).
/// Checks on-demand local storage first before falling back to bundled assets,
/// and bounds memory usage with a 15-page LRU sliding window.
class MushafFonts {
  MushafFonts._();

  static const int _maxCachedPages = 15;
  static final LinkedHashMap<int, Future<void>> _loading = LinkedHashMap();

  static String familyFor(int page) => 'QCF2${page.toString().padLeft(3, '0')}';

  static Future<void> ensure(int page) {
    final existing = _loading.remove(page);
    if (existing != null) {
      _loading[page] = existing;
      return existing;
    }

    if (_loading.length >= _maxCachedPages) {
      _loading.remove(_loading.keys.first);
    }

    final future = _loadPageFont(page);
    _loading[page] = future;
    return future;
  }

  static Future<void> _loadPageFont(int page) async {
    final family = familyFor(page);
    final loader = FontLoader(family);

    final supportDir = await getApplicationSupportDirectory();
    final localFile = File('${supportDir.path}/fonts/mushaf_v2/$family.ttf');

    if (await localFile.exists()) {
      final bytes = await localFile.readAsBytes();
      loader.addFont(Future.value(ByteData.sublistView(bytes)));
    } else {
      loader.addFont(rootBundle.load('assets/fonts/mushaf_v2/$family.ttf'));
    }

    await loader.load();
  }
}
