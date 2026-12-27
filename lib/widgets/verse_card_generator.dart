import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../data/quran_repository.dart';

enum _VerseCardTheme { gold, obsidian, ivory, emerald }

class VerseCardGeneratorDialog extends StatefulWidget {
  const VerseCardGeneratorDialog({
    super.key,
    required this.verse,
    required this.surahName,
  });

  final Verse verse;
  final String surahName;

  @override
  State<VerseCardGeneratorDialog> createState() =>
      _VerseCardGeneratorDialogState();
}

class _VerseCardGeneratorDialogState extends State<VerseCardGeneratorDialog> {
  final GlobalKey _boundaryKey = GlobalKey();
  _VerseCardTheme _selectedTheme = _VerseCardTheme.gold;
  bool _sharing = false;

  ({List<Color> gradient, Color text, Color accent, Color border, String label})
      _themeConfig(_VerseCardTheme theme) {
    switch (theme) {
      case _VerseCardTheme.obsidian:
        return (
          gradient: const [Color(0xFF15141A), Color(0xFF0A0A0D)],
          text: const Color(0xFFF4F0E7),
          accent: const Color(0xFFD8B76A),
          border: const Color(0x40FFFFFF),
          label: 'ليلي',
        );
      case _VerseCardTheme.ivory:
        return (
          gradient: const [Color(0xFFF7F1E3), Color(0xFFE6D9BE)],
          text: const Color(0xFF1A1610),
          accent: const Color(0xFF8C6B28),
          border: const Color(0x80D8B76A),
          label: 'عاجي',
        );
      case _VerseCardTheme.emerald:
        return (
          gradient: const [Color(0xFF0F2922), Color(0xFF081914)],
          text: const Color(0xFFF4F0E7),
          accent: const Color(0xFF34D399),
          border: const Color(0x6610B981),
          label: 'زمردي',
        );
      case _VerseCardTheme.gold:
        return (
          gradient: const [Color(0xFF1E1911), Color(0xFF0E0D0B)],
          text: const Color(0xFFF4F0E7),
          accent: const Color(0xFFD8B76A),
          border: const Color(0x80D8B76A),
          label: 'ذهبي',
        );
    }
  }

  Future<void> _shareAsImage() async {
    if (_sharing) return;
    setState(() => _sharing = true);
    final caption =
        '﴿${widget.verse.text}﴾\n[سورة ${widget.surahName} - آية ${widget.verse.ayah}]\nتطبيق القرآن الكريم';
    try {
      final boundary = _boundaryKey.currentContext?.findRenderObject()
          as RenderRepaintBoundary?;
      if (boundary == null) {
        await Share.share(caption);
        return;
      }
      final image = await boundary.toImage(pixelRatio: 3.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) {
        await Share.share(caption);
        return;
      }
      final dir = await getTemporaryDirectory();
      final file = File(
        '${dir.path}/ayah_${widget.verse.surah}_${widget.verse.ayah}.png',
      );
      await file.writeAsBytes(byteData.buffer.asUint8List());
      await Share.shareXFiles([XFile(file.path)], text: caption);
    } catch (_) {
      await Share.share(caption);
    } finally {
      if (mounted) {
        setState(() => _sharing = false);
        Navigator.pop(context);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final cfg = _themeConfig(_selectedTheme);

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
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
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
            const SizedBox(height: 14),
            RepaintBoundary(
              key: _boundaryKey,
              child: Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: cfg.gradient,
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: cfg.border, width: 1.5),
                ),
                child: Column(
                  children: [
                    Icon(
                      Icons.format_quote_rounded,
                      size: 32,
                      color: cfg.accent,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      '﴿${widget.verse.text}﴾',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'Amiri',
                        fontSize: 20,
                        height: 1.85,
                        fontWeight: FontWeight.bold,
                        color: cfg.text,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Divider(color: cfg.accent.withValues(alpha: 0.35)),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'سورة ${widget.surahName} · آية ${widget.verse.ayah}',
                          style: TextStyle(
                            fontSize: 12,
                            color: cfg.accent,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          'القرآن الكريم',
                          style: TextStyle(
                            fontSize: 11,
                            color: cfg.text.withValues(alpha: 0.65),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: _VerseCardTheme.values.map((theme) {
                final item = _themeConfig(theme);
                final selected = _selectedTheme == theme;
                return ChoiceChip(
                  label: Text(item.label),
                  selected: selected,
                  onSelected: (_) => setState(() => _selectedTheme = theme),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _sharing ? null : () => Navigator.pop(context),
                    child: const Text('إلغاء'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: _sharing ? null : _shareAsImage,
                    icon: _sharing
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.share_rounded),
                    label: const Text('مشاركة كصورة'),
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
