import 'dart:async';
import 'package:flutter/material.dart';

import '../data/prayer.dart';
import '../screens/prayer_screen.dart';

/// Persistent top Prayer Times strip showing the next prayer countdown and
/// the 5 daily prayers, inspired by the Bosalty dashboard header.
class PrayerStripBanner extends StatefulWidget {
  const PrayerStripBanner({super.key});

  @override
  State<PrayerStripBanner> createState() => _PrayerStripBannerState();
}

class _PrayerStripBannerState extends State<PrayerStripBanner> {
  static const Map<String, String> _fallbackTimes = {
    'Fajr': '04:32',
    'Dhuhr': '12:05',
    'Asr': '15:28',
    'Maghrib': '18:02',
    'Isha': '19:22',
  };

  Map<String, String> _times = _fallbackTimes;
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    _loadPrayerTimes();
    _ticker = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() {});
    });
  }

  Future<void> _loadPrayerTimes() async {
    try {
      final cached = await cachedPrayerTimes();
      if (cached != null && mounted) {
        setState(() => _times = cached);
        return;
      }
      final fresh = await fetchPrayerTimes();
      if (mounted) setState(() => _times = fresh);
    } catch (_) {
      // Keep fallback times silently when offline or location is denied.
    }
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  (String key, String countdown) _nextPrayerInfo() {
    final now = DateTime.now();
    final currentMinutes = now.hour * 60 + now.minute;

    for (final k in prayerKeys) {
      final parts = (_times[k] ?? '00:00').split(':');
      final m = int.parse(parts[0]) * 60 + int.parse(parts[1]);
      if (m >= currentMinutes) {
        final diff = m - currentMinutes;
        final h = diff ~/ 60;
        final min = diff % 60;
        final label = h > 0 ? 'بعد $h س $min د' : 'بعد $min د';
        return (k, label);
      }
    }

    // Wrap to tomorrow's Fajr
    final fajrParts = (_times['Fajr'] ?? '04:30').split(':');
    final fajrMinutes = int.parse(fajrParts[0]) * 60 + int.parse(fajrParts[1]);
    final diff = (24 * 60 - currentMinutes) + fajrMinutes;
    final h = diff ~/ 60;
    final min = diff % 60;
    return ('Fajr', 'بعد $h س $min د');
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final accent = cs.primary;
    final (nextKey, countdown) = _nextPrayerInfo();

    return InkWell(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const PrayerScreen()),
      ),
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: cs.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: accent.withValues(alpha: 0.25)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(Icons.mosque_rounded, size: 16, color: accent),
                const SizedBox(width: 6),
                Text(
                  'الصلاة القادمة: ${prayerLabel(nextKey, false)}',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: cs.onSurface,
                  ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Text(
                    countdown,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: accent,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: prayerKeys.map((k) {
                final isNext = k == nextKey;
                return Expanded(
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 2),
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    decoration: BoxDecoration(
                      color: isNext
                          ? accent.withValues(alpha: 0.16)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(10),
                      border: isNext
                          ? Border.all(color: accent.withValues(alpha: 0.4))
                          : null,
                    ),
                    child: Column(
                      children: [
                        Text(
                          prayerLabel(k, false),
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight:
                                isNext ? FontWeight.bold : FontWeight.w500,
                            color: isNext ? accent : cs.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _times[k] ?? '--:--',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: isNext ? accent : cs.onSurface,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }
}
