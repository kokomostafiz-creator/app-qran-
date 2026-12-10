import 'package:flutter/material.dart';

import '../data/quran_repository.dart';
import '../l10n.dart';
import '../theme/app_theme.dart';
import 'mushaf_screen.dart';

/// Removes tashkeel, tatweel and alef/yeh/teh-marbuta variants so searches match loosely.
String normalizeArabic(String input) {
  final buffer = StringBuffer();
  for (final rune in input.runes) {
    final c = String.fromCharCode(rune);
    // Tashkeel, Quranic marks, tatweel.
    if ((rune >= 0x064B && rune <= 0x065F) || rune == 0x0670 || (rune >= 0x06D6 && rune <= 0x06ED) || rune == 0x0640) {
      continue;
    }
    switch (c) {
      case 'أ':
      case 'إ':
      case 'آ':
      case 'ٱ':
        buffer.write('ا');
      case 'ى':
        buffer.write('ي');
      case 'ة':
        buffer.write('ه');
      default:
        buffer.write(c);
    }
  }
  return buffer.toString().trim();
}

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _controller = TextEditingController();
  String _query = '';

  // Built once: every verse with its normalized text and mushaf page.
  static List<_Hit>? _index;

  static List<_Hit> _buildIndex() {
    final hits = <_Hit>[];
    for (final page in QuranRepository.instance.pages) {
      for (final v in page.verses) {
        hits.add(_Hit(verse: v, page: page.number, normalized: normalizeArabic(v.text)));
      }
    }
    return hits;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final repo = QuranRepository.instance;
    _index ??= _buildIndex();
    final q = normalizeArabic(_query);
    final results = q.isEmpty
        ? const <_Hit>[]
        : _index!.where((h) => h.normalized.contains(q)).take(200).toList();

    return Scaffold(
      appBar: AppBar(
        title: TextField(
          controller: _controller,
          autofocus: true,
          textDirection: TextDirection.rtl,
          decoration: InputDecoration(hintText: context.tr('search_hint'), border: InputBorder.none),
          onChanged: (v) => setState(() => _query = v),
        ),
      ),
      body: q.isEmpty
          ? const SizedBox.shrink()
          : results.isEmpty
              ? Center(child: Text(context.tr('no_results')))
              : ListView.separated(
                  itemCount: results.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, i) {
                    final h = results[i];
                    final surah = repo.surahs[h.verse.surah - 1].name;
                    return ListTile(
                      title: Text(
                        h.verse.text,
                        textDirection: TextDirection.rtl,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontFamily: 'Amiri', fontSize: 20),
                      ),
                      subtitle: Text('$surah - ${h.verse.ayah} - ${context.tr('page')} ${h.page}'),
                      trailing: const Icon(Icons.chevron_left, color: AppColors.gold),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => MushafScreen(initialPage: h.page)),
                      ),
                    );
                  },
                ),
    );
  }
}

class _Hit {
  const _Hit({required this.verse, required this.page, required this.normalized});

  final Verse verse;
  final int page;
  final String normalized;
}
