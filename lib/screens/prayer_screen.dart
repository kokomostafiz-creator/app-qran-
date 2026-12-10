import 'dart:async';

import 'package:flutter/material.dart';

import '../app_settings.dart';
import '../data/prayer.dart';
import '../notifications.dart';
import '../theme/app_theme.dart';

/// Prayer times for today, and the muezzin: a notification at each prayer time.
class PrayerScreen extends StatefulWidget {
  const PrayerScreen({super.key});

  @override
  State<PrayerScreen> createState() => _PrayerScreenState();
}

class _PrayerScreenState extends State<PrayerScreen> {
  Map<String, String>? _times;
  bool _loading = false;
  String? _error;
  String? _hijriDate;
  String? _gregorianDate;
  DateTime _now = DateTime.now();
  Timer? _clockTimer;

  @override
  void initState() {
    super.initState();
    _clockTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
    Future.wait([cachedPrayerTimes(), cachedPrayerDates()]).then((values) {
      if (mounted) {
        final dates = values[1] as (String?, String?);
        setState(() {
          _times = values[0] as Map<String, String>?;
          _hijriDate = dates.$1;
          _gregorianDate = dates.$2;
        });
      }
    });
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    super.dispose();
  }

  Future<void> _refresh(AppSettings settings) async {
    final english = settings.isEnglish;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final times = await fetchPrayerTimes();
      final dates = await cachedPrayerDates();
      if (settings.muezzinOn) {
        await WirdNotifications.requestPermission();
        await schedulePrayerAlerts(times, english);
      }
      if (mounted) {
        setState(() {
          _times = times;
          _hijriDate = dates.$1;
          _gregorianDate = dates.$2;
          _now = DateTime.now();
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _error = english
            ? 'Could not get prayer times. Check location and internet.\n($e)'
            : 'تعذّر تحميل أوقات الصلاة. تأكد من الموقع والإنترنت.\n($e)');
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _toggleMuezzin(AppSettings settings, bool on) async {
    if (on) {
      final allowed = await WirdNotifications.requestPermission();
      if (!allowed) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
                content: Text(settings.isEnglish
                    ? 'Notifications are not allowed.'
                    : 'الإشعارات غير مسموحة.')),
          );
        }
        return;
      }
      await settings.setMuezzin(true);
      await _refresh(settings);
    } else {
      await settings.setMuezzin(false);
      await WirdNotifications.cancelPrayers();
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = SettingsScope.of(context);
    final english = settings.isEnglish;
    final gold = AppColors.gold;
    final next = _times == null ? null : _nextPrayer(_times!, _now);

    return Scaffold(
      appBar: AppBar(title: Text(english ? 'Prayer times' : 'أوقات الصلاة')),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          Card(
            child: SwitchListTile(
              secondary: Icon(Icons.campaign, color: gold),
              title: Text(english
                  ? 'Muezzin (prayer alerts)'
                  : 'المؤذن (تنبيه الصلاة)'),
              subtitle: Text(english
                  ? 'A notification at each prayer time'
                  : 'إشعار عند كل صلاة'),
              value: settings.muezzinOn,
              onChanged: (v) => _toggleMuezzin(settings, v),
            ),
          ),
          Card(
            child: ListTile(
              leading: Icon(Icons.refresh, color: gold),
              title: Text(english ? 'Update times' : 'تحديث الأوقات'),
              trailing: _loading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : null,
              onTap: _loading ? null : () => _refresh(settings),
            ),
          ),
          if (_times != null && next != null) ...[
            const SizedBox(height: 10),
            _PrayerOverviewCard(
              times: _times!,
              hijriDate: _hijriDate,
              gregorianDate: _gregorianDate,
              next: next,
              now: _now,
              english: english,
            ),
          ],
          if (_error != null)
            Padding(
              padding: const EdgeInsets.all(12),
              child: Text(_error!, textAlign: TextAlign.center),
            ),
        ],
      ),
    );
  }
}

class _NextPrayer {
  const _NextPrayer(this.key, this.time, this.at);

  final String key;
  final String time;
  final DateTime at;
}

_NextPrayer _nextPrayer(Map<String, String> times, DateTime now) {
  for (final key in prayerKeys) {
    final parts = times[key]!.split(':');
    final candidate = DateTime(
        now.year, now.month, now.day, int.parse(parts[0]), int.parse(parts[1]));
    if (candidate.isAfter(now)) return _NextPrayer(key, times[key]!, candidate);
  }
  final fajr = times['Fajr']!.split(':');
  final tomorrow = DateTime(
      now.year, now.month, now.day + 1, int.parse(fajr[0]), int.parse(fajr[1]));
  return _NextPrayer('Fajr', times['Fajr']!, tomorrow);
}

String _formatPrayerTime(String raw, bool english) {
  final parts = raw.split(':');
  final hour = int.parse(parts[0]);
  final minute = int.parse(parts[1]);
  final marker = hour < 12 ? (english ? 'AM' : 'ص') : (english ? 'PM' : 'م');
  final hour12 = hour % 12 == 0 ? 12 : hour % 12;
  return '$hour12:${minute.toString().padLeft(2, '0')} $marker';
}

class _PrayerOverviewCard extends StatelessWidget {
  const _PrayerOverviewCard({
    required this.times,
    required this.hijriDate,
    required this.gregorianDate,
    required this.next,
    required this.now,
    required this.english,
  });

  final Map<String, String> times;
  final String? hijriDate;
  final String? gregorianDate;
  final _NextPrayer next;
  final DateTime now;
  final bool english;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final remaining = next.at.difference(now);
    final hours = remaining.inHours;
    final minutes = remaining.inMinutes.remainder(60);
    final seconds = remaining.inSeconds.remainder(60);
    final countdown = '${hours.toString().padLeft(2, '0')}:'
        '${minutes.toString().padLeft(2, '0')}:'
        '${seconds.toString().padLeft(2, '0')}';
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: colors.primary.withValues(alpha: .38)),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                    hijriDate ?? (english ? 'Hijri date' : 'التاريخ الهجري'),
                    style: TextStyle(
                        color: colors.onSurfaceVariant, fontSize: 12)),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(gregorianDate ?? _gregorianToday(english),
                    textAlign: TextAlign.end,
                    style: TextStyle(
                        color: colors.onSurfaceVariant, fontSize: 12)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Divider(color: colors.primary.withValues(alpha: .2), height: 1),
          const SizedBox(height: 14),
          Text(english ? 'Next prayer' : 'الصلاة القادمة',
              style: TextStyle(color: colors.onSurfaceVariant)),
          const SizedBox(height: 3),
          Text(prayerLabel(next.key, english),
              style: TextStyle(
                  fontFamily: 'Amiri',
                  fontWeight: FontWeight.bold,
                  fontSize: 28,
                  color: colors.primary)),
          Text(_formatPrayerTime(next.time, english),
              style:
                  const TextStyle(fontSize: 20, fontWeight: FontWeight.w600)),
          const SizedBox(height: 4),
          Text(
            english ? 'Remaining $countdown' : 'متبقي $countdown',
            style: TextStyle(color: colors.onSurfaceVariant),
          ),
          const SizedBox(height: 14),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final key in prayerKeys)
                  Container(
                    width: 69,
                    margin: const EdgeInsetsDirectional.only(end: 5),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 4, vertical: 9),
                    decoration: BoxDecoration(
                      color: key == next.key
                          ? colors.primary.withValues(alpha: .16)
                          : colors.surfaceContainerHighest
                              .withValues(alpha: .45),
                      borderRadius: BorderRadius.circular(14),
                      border: key == next.key
                          ? Border.all(
                              color: colors.primary.withValues(alpha: .55))
                          : null,
                    ),
                    child: Column(
                      children: [
                        Text(prayerLabel(key, english),
                            maxLines: 1,
                            style: TextStyle(
                                fontSize: 11,
                                color: key == next.key
                                    ? colors.primary
                                    : colors.onSurfaceVariant,
                                fontWeight: FontWeight.w600)),
                        const SizedBox(height: 4),
                        Text(_formatPrayerTime(times[key]!, english),
                            textDirection: TextDirection.ltr,
                            maxLines: 1,
                            style: const TextStyle(
                                fontSize: 10, fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

String _gregorianToday(bool english) {
  final now = DateTime.now();
  const enMonths = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec'
  ];
  const arMonths = [
    'يناير',
    'فبراير',
    'مارس',
    'أبريل',
    'مايو',
    'يونيو',
    'يوليو',
    'أغسطس',
    'سبتمبر',
    'أكتوبر',
    'نوفمبر',
    'ديسمبر'
  ];
  return english
      ? '${enMonths[now.month - 1]} ${now.day}, ${now.year}'
      : '${now.day} ${arMonths[now.month - 1]} ${now.year}';
}
