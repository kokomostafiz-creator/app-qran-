import 'dart:convert';

import 'package:http/http.dart' as http;

/// Loads word-level meanings from Quranpedia on demand; this content is not bundled.
class WordMeanings {
  WordMeanings._();

  static final Map<String, Future<List<WordMeaningBook>>> _cache = {};

  static Future<List<WordMeaningBook>> load(int surah, int ayah) {
    final key = '$surah:$ayah';
    return _cache.putIfAbsent(key, () async {
      try {
        final uri = Uri.https(
          'api.quranpedia.net',
          '/v1/ayah/$surah/$ayah/meanings',
        );
        final response =
            await http.get(uri).timeout(const Duration(seconds: 15));
        if (response.statusCode != 200) {
          throw Exception('HTTP ${response.statusCode}');
        }
        final decoded = jsonDecode(response.body);
        if (decoded is! List)
          throw const FormatException('Unexpected response');
        return decoded
            .whereType<Map<String, dynamic>>()
            .map(WordMeaningBook.fromJson)
            .where((book) => book.words.isNotEmpty)
            .toList(growable: false);
      } catch (_) {
        _cache.remove(key);
        rethrow;
      }
    });
  }
}

class WordMeaningBook {
  const WordMeaningBook({
    required this.title,
    required this.author,
    required this.words,
  });

  final String title;
  final String author;
  final List<WordMeaning> words;

  factory WordMeaningBook.fromJson(Map<String, dynamic> json) {
    final info = json['book_info'] as Map<String, dynamic>? ?? const {};
    final rawWords = json['words'] as List? ?? const [];
    return WordMeaningBook(
      title: info['name'] as String? ?? 'غريب القرآن',
      author: info['author'] as String? ?? '',
      words: rawWords
          .whereType<Map<String, dynamic>>()
          .map(WordMeaning.fromJson)
          .toList(growable: false),
    );
  }
}

class WordMeaning {
  const WordMeaning({required this.text, required this.meaning});

  final String text;
  final String meaning;

  factory WordMeaning.fromJson(Map<String, dynamic> json) => WordMeaning(
        text: json['text'] as String? ?? '',
        meaning: json['meaning'] as String? ?? '',
      );
}
