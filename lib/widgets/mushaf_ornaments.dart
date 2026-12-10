import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Eight-petal rosette used at corners and ends of ornaments.
void _rosette(Canvas canvas, Offset c, double r, Color fill, Color centre) {
  final petal = Paint()..color = fill;
  for (var i = 0; i < 8; i++) {
    final a = 2 * math.pi * i / 8;
    final p = Offset(c.dx + r * math.cos(a), c.dy + r * math.sin(a));
    canvas.drawCircle(p, r * 0.5, petal);
  }
  canvas.drawCircle(c, r * 0.6, Paint()..color = centre);
  canvas.drawCircle(
    c,
    r * 0.6,
    Paint()
      ..color = fill
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1,
  );
}

/// Frame around a mushaf page. [ornate] adds the large cartouches used on the first pages.
class PageFramePainter extends CustomPainter {
  PageFramePainter({required this.ornate, this.dark = false});

  final bool ornate;
  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    final gold = AppColors.gold;
    final center = dark ? AppColors.cardDark : AppColors.bgDark;
    final outline =
        RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(14));

    // Outer thick frame, inner thin frame.
    canvas.drawRRect(
      outline.deflate(2),
      Paint()
        ..color = gold
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4,
    );
    canvas.drawRRect(
      outline.deflate(12),
      Paint()
        ..color = gold.withValues(alpha: 0.75)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );

    // Corner rosettes.
    for (final c in [
      const Offset(20, 20),
      Offset(size.width - 20, 20),
      Offset(20, size.height - 20),
      Offset(size.width - 20, size.height - 20),
    ]) {
      _rosette(canvas, c, 11, gold, center);
    }

    if (ornate) {
      // Top and bottom cartouches with a pointed arch, like the first pages.
      final w = size.width * 0.62;
      final left = (size.width - w) / 2;
      for (final top in [true, false]) {
        final y = top ? 6.0 : size.height - 6;
        final dir = top ? 1.0 : -1.0;
        final path = Path()
          ..moveTo(left, y)
          ..quadraticBezierTo(
              left + w * 0.05, y + dir * 34, size.width / 2, y + dir * 46)
          ..quadraticBezierTo(
              size.width - left - w * 0.05, y + dir * 34, size.width - left, y);
        canvas.drawPath(
          path,
          Paint()
            ..color = gold
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.5,
        );
        canvas.drawPath(
          path,
          Paint()..color = center.withValues(alpha: 0.05),
        );
        _rosette(canvas, Offset(size.width / 2, y + dir * 46), 9, gold, center);
      }
    }
  }

  @override
  bool shouldRepaint(covariant PageFramePainter old) =>
      old.ornate != ornate || old.dark != dark;
}

/// Surah name banner: cream panel with gold double border and rosettes at both ends.
class SurahBanner extends StatelessWidget {
  const SurahBanner({super.key, required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return CustomPaint(
      painter: _BannerPainter(dark: dark),
      child: Center(
        child: Text(
          'سورة $name',
          style: TextStyle(
            fontFamily: 'Amiri',
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: Theme.of(context).colorScheme.onSurface,
          ),
        ),
      ),
    );
  }
}

class _BannerPainter extends CustomPainter {
  const _BannerPainter({required this.dark});

  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    final gold = AppColors.gold;
    final center = dark ? AppColors.cardDark : AppColors.bgDark;
    final paper = dark ? AppColors.cardDark : AppColors.paper;
    final ink = dark ? AppColors.textLight : const Color(0xFF1A1A1A);
    final w = size.width;
    final h = size.height;
    const endW = 58.0;

    final outer = Rect.fromLTWH(2, 2, w - 4, h - 4);
    // Cream panel behind the whole banner.
    canvas.drawRect(outer, Paint()..color = paper);

    // Double ink border like the reference banners.
    canvas.drawRect(
      outer,
      Paint()
        ..color = ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2,
    );
    canvas.drawRect(
      outer.deflate(4),
      Paint()
        ..color = ink.withValues(alpha: 0.6)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );

    // Dividers between the end panels and the name panel.
    final divider = Paint()
      ..color = ink
      ..strokeWidth = 1.4;
    canvas.drawLine(Offset(endW, 2), Offset(endW, h - 2), divider);
    canvas.drawLine(Offset(w - endW, 2), Offset(w - endW, h - 2), divider);

    // Ornaments in both end panels: a large rosette with two smaller ones and a diamond.
    final cy = h / 2;
    for (final cx in [endW / 2, w - endW / 2]) {
      _rosette(canvas, Offset(cx, cy), h * 0.34, gold, paper);
      _rosette(canvas, Offset(cx, cy), h * 0.16, center, gold);
      final d = Path()
        ..moveTo(cx, cy - h * 0.46)
        ..lineTo(cx + 5, cy)
        ..lineTo(cx, cy + h * 0.46)
        ..lineTo(cx - 5, cy)
        ..close();
      canvas.drawPath(d, Paint()..color = ink.withValues(alpha: 0.35));
    }

    // Small gold dots along the top and bottom edges of the name panel.
    for (double x = endW + 16; x < w - endW - 8; x += 22) {
      canvas.drawCircle(Offset(x, 6), 1.4, Paint()..color = gold);
      canvas.drawCircle(Offset(x, h - 6), 1.4, Paint()..color = gold);
    }
  }

  @override
  bool shouldRepaint(covariant _BannerPainter old) => old.dark != dark;
}
