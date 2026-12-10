import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../data/quran_repository.dart';

class VerseCardGeneratorDialog extends StatelessWidget {
  const VerseCardGeneratorDialog({
    super.key,
    required this.verse,
    required this.surahName,
  });

  final Verse verse;
  final String surahName;

  void _shareText(BuildContext context) {
    final text = '﴿${verse.text}﴾\n[سورة $surahName - آية ${verse.ayah}]\nتطبيق القرآن الكريم';
    Share.share(text);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'بطاقة الآية',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: colors.primary,
              ),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    colors.primaryContainer,
                    colors.secondaryContainer,
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: colors.outline.withAlpha(50)),
              ),
              child: Column(
                children: [
                  const Icon(Icons.format_quote_rounded, size: 36),
                  const SizedBox(height: 12),
                  Text(
                    verse.text,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontFamily: 'Amiri',
                      fontSize: 20,
                      height: 1.8,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'سورة $surahName · الآية ${verse.ayah}',
                    style: TextStyle(
                      fontSize: 14,
                      color: colors.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('إلغاء'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () {
                      Navigator.pop(context);
                      _shareText(context);
                    },
                    icon: const Icon(Icons.share_rounded),
                    label: const Text('مشاركة'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
