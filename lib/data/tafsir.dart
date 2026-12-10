import 'dart:convert';
import 'dart:io' show gzip;

import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

import 'quran_repository.dart';

/// Available tafsir books. Each one is keyed by "surah:ayah".
enum TafsirBook {
  muyassar('التفسير الميسر', 'Tafsir Al-Muyassar',
      'assets/data/tafsir_muyassar.json', false),
  shaarawi('تفسير الشعراوي', 'Tafsir Al-Shaarawi',
      'assets/data/tafsir_shaarawi.json.gz', true),
  ibnKathir('تفسير ابن كثير (يتطلب الإنترنت)', 'Tafsir Ibn Kathir (online)', '',
      false,
      apiBookId: 331);

  const TafsirBook(this.nameAr, this.nameEn, this.asset, this.gzipped,
      {this.apiBookId});

  final String nameAr;
  final String nameEn;
  final String asset;
  final bool gzipped;
  final int? apiBookId;
}

/// Data from quranpedia.net (free to use in apps; a link to quranpedia.net is appreciated).
class Tafsir {
  Tafsir._();

  static final Map<TafsirBook, Map<String, String>> _cache = {};
  static final Map<String, Future<String>> _onlineCache = {};

  static Future<Map<String, String>> load(
      [TafsirBook book = TafsirBook.muyassar]) async {
    if (book.apiBookId != null) {
      throw StateError('Online tafsir must be loaded for a set of verses.');
    }
    final existing = _cache[book];
    if (existing != null) return existing;
    final data = await rootBundle.load(book.asset);
    final bytes =
        data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
    final raw = book.gzipped ? gzip.decode(bytes) : bytes;
    final decoded = (json.decode(utf8.decode(raw)) as Map<String, dynamic>)
        .map((k, v) => MapEntry(k, v as String));
    return _cache[book] = decoded;
  }

  static Future<Map<String, String>> loadForVerses(
      TafsirBook book, Iterable<Verse> verses) async {
    if (book.apiBookId == null) {
      final contents = await load(book);
      return {
        for (final verse in verses)
          '${verse.surah}:${verse.ayah}':
              contents['${verse.surah}:${verse.ayah}'] ?? '',
      };
    }

    final entries = await Future.wait(verses.map((verse) async {
      final key = '${verse.surah}:${verse.ayah}';
      final text = await _loadOnlineAyah(verse, book.apiBookId!);
      return MapEntry(key, text);
    }));
    return Map.fromEntries(entries);
  }

  static Future<String> _loadOnlineAyah(Verse verse, int bookId) {
    final key = '$bookId:${verse.surah}:${verse.ayah}';
    return _onlineCache.putIfAbsent(key, () async {
      try {
        final uri = Uri.https('api.quranpedia.net',
            '/v1/ayah/${verse.surah}/${verse.ayah}/book/$bookId');
        final response =
            await http.get(uri).timeout(const Duration(seconds: 12));
        if (response.statusCode != 200) {
          throw StateError('Tafsir service returned ${response.statusCode}.');
        }
        final data = json.decode(response.body) as Map<String, dynamic>;
        final content = data['content'];
        if (content is! List) return '';
        return content
            .whereType<Map<String, dynamic>>()
            .map((part) => part['text'] as String? ?? '')
            .where((text) => text.trim().isNotEmpty)
            .join('\n\n');
      } catch (_) {
        _onlineCache.remove(key);
        rethrow;
      }
    });
  }
}
