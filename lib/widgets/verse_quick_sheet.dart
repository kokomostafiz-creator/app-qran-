import 'package:flutter/material.dart';

import '../app_settings.dart';
import '../data/quran_repository.dart';
import '../data/tafsir.dart';
import '../screens/audio_screen.dart';
import 'verse_card_generator.dart';

class VerseQuickSheet extends StatefulWidget {
  const VerseQuickSheet({
    super.key,
    required this.verse,
    required this.page,
  });

  final Verse verse;
  final int page;

  static void show(BuildContext context, Verse verse, int page) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => VerseQuickSheet(verse: verse, page: page),
    );
  }

  @override
  State<VerseQuickSheet> createState() => _VerseQuickSheetState();
}

class _VerseQuickSheetState extends State<VerseQuickSheet> {
  String? _tafsirText;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadTafsir();
  }

  Future<void> _loadTafsir() async {
    try {
      final map = await Tafsir.loadForVerses(
          TafsirBook.muyassar, [widget.verse]);
      if (mounted) {
        setState(() {
          _tafsirText = map['${widget.verse.surah}:${widget.verse.ayah}'];
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final settings = SettingsScope.of(context);
    final surahObj = QuranRepository.instance.surahs[widget.verse.surah - 1];
    final isBookmarked = settings.bookmarks
        .any((b) => b.surah == widget.verse.surah && b.ayah == widget.verse.ayah);

    return Container(
      decoration: BoxDecoration(
        color: theme.scaffoldBackgroundColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.fromLTRB(
        20,
        12,
        20,
        MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: colors.onSurfaceVariant.withAlpha(80),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'سورة ${surahObj.name} · آية ${widget.verse.ayah}',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: colors.primary,
                ),
              ),
              Row(
                children: [
                  IconButton(
                    icon: Icon(
                      isBookmarked ? Icons.bookmark : Icons.bookmark_outline,
                      color: isBookmarked ? colors.primary : colors.onSurface,
                    ),
                    onPressed: () {
                      settings.toggleBookmark(
                        surah: widget.verse.surah,
                        ayah: widget.verse.ayah,
                        page: widget.page,
                      );
                      setState(() {});
                    },
                  ),
                  IconButton(
                    icon: const Icon(Icons.share_outlined),
                    onPressed: () {
                      Navigator.pop(context);
                      showDialog<void>(
                        context: context,
                        builder: (ctx) => VerseCardGeneratorDialog(
                          verse: widget.verse,
                          surahName: surahObj.name,
                        ),
                      );
                    },
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: colors.surfaceContainerHighest.withAlpha(100),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Text(
              widget.verse.text,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: 'Amiri',
                fontSize: 22,
                height: 1.8,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'التفسير الميسر',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: colors.onSurface,
            ),
          ),
          const SizedBox(height: 8),
          if (_loading)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: CircularProgressIndicator(),
              ),
            )
          else
            Text(
              _tafsirText ?? 'لا يوجد تفسير متوفر حالياً.',
              style: TextStyle(
                fontSize: 14,
                height: 1.6,
                color: colors.onSurfaceVariant,
              ),
            ),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (ctx) => AudioScreen(
                    surahId: widget.verse.surah,
                    page: widget.page,
                    startAyah: widget.verse.ayah,
                    initialMode: RangeMode.ayah,
                  ),
                ),
              );
            },
            icon: const Icon(Icons.play_arrow_rounded),
            label: const Text('استماع إلى هذه الآية'),
          ),
        ],
      ),
    );
  }
}
