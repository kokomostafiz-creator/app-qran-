import 'package:flutter/material.dart';

import '../app_settings.dart';
import '../data/quran_repository.dart';
import '../data/tafsir.dart';
import '../l10n.dart';
import '../theme/app_theme.dart';

/// Shows the tafsir of every ayah on one mushaf page. The reader can switch between books.
class TafsirScreen extends StatefulWidget {
  const TafsirScreen({super.key, required this.page});

  final int page;

  @override
  State<TafsirScreen> createState() => _TafsirScreenState();
}

class _TafsirScreenState extends State<TafsirScreen> {
  TafsirBook _book = TafsirBook.muyassar;

  @override
  Widget build(BuildContext context) {
    final repo = QuranRepository.instance;
    final verses = repo.pages[widget.page - 1].verses;
    final english = SettingsScope.of(context).isEnglish;

    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('tafsir')),
        actions: [
          PopupMenuButton<TafsirBook>(
            icon: const Icon(Icons.library_books_outlined),
            tooltip: english ? 'Tafsir book' : 'اختيار التفسير',
            onSelected: (b) => setState(() => _book = b),
            itemBuilder: (_) => [
              for (final b in TafsirBook.values)
                PopupMenuItem(
                  value: b,
                  child: Text(english ? b.nameEn : b.nameAr),
                ),
            ],
          ),
        ],
      ),
      body: FutureBuilder<Map<String, String>>(
        key: ValueKey(_book),
        future: Tafsir.loadForVerses(_book, verses),
        builder: (context, snap) {
          if (snap.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  _book.apiBookId != null
                      ? (english
                          ? 'This tafsir needs an internet connection. Please try again.'
                          : 'تفسير ابن كثير يحتاج إلى اتصال بالإنترنت. حاول مرة أخرى.')
                      : (english
                          ? 'Could not load tafsir.'
                          : 'تعذّر تحميل التفسير.'),
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final map = snap.data!;
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: verses.length + (_book.apiBookId != null ? 1 : 0),
            separatorBuilder: (_, __) => const Divider(height: 32),
            itemBuilder: (context, i) {
              if (_book.apiBookId != null && i == 0) {
                return Text(
                  english
                      ? 'Online tafsir data: Quranpedia.net'
                      : 'مصدر التفسير: الموسوعة القرآنية Quranpedia.net • يحتاج إلى الإنترنت',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall,
                );
              }
              final verseIndex = i - (_book.apiBookId != null ? 1 : 0);
              final v = verses[verseIndex];
              final surah = repo.surahs[v.surah - 1].name;
              final body = map['${v.surah}:${v.ayah}'] ?? '';
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    '$surah - ${v.ayah}',
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, color: AppColors.gold),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    v.text,
                    textDirection: TextDirection.rtl,
                    style: TextStyle(
                        fontFamily: SettingsScope.of(context).quranFontFamily,
                        fontSize: 22,
                        height: 1.6),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    body,
                    textDirection: TextDirection.rtl,
                    style: TextStyle(
                        fontFamily: SettingsScope.of(context).quranFontFamily,
                        fontSize: 16,
                        height: 1.8),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}
