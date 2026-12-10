import 'dart:convert';

import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../notifications.dart';
import 'home_widget_sync.dart';

/// Prayer keys as returned by the Aladhan API.
const prayerKeys = ['Fajr', 'Dhuhr', 'Asr', 'Maghrib', 'Isha'];

String prayerLabel(String key, bool english) {
  if (english)
    return key == 'Fajr'
        ? 'Fajr'
        : key == 'Dhuhr'
            ? 'Dhuhr'
            : key == 'Asr'
                ? 'Asr'
                : key == 'Maghrib'
                    ? 'Maghrib'
                    : 'Isha';
  switch (key) {
    case 'Fajr':
      return 'الفجر';
    case 'Dhuhr':
      return 'الظهر';
    case 'Asr':
      return 'العصر';
    case 'Maghrib':
      return 'المغرب';
    default:
      return 'العشاء';
  }
}

String _two(int n) => n.toString().padLeft(2, '0');

String _dayKey(DateTime d) => '${d.year}-${_two(d.month)}-${_two(d.day)}';

/// Gets the device position (asks for permission if needed). Throws if not allowed.
Future<Position> currentPosition() async {
  var permission = await Geolocator.checkPermission();
  if (permission == LocationPermission.denied) {
    permission = await Geolocator.requestPermission();
  }
  if (permission == LocationPermission.denied ||
      permission == LocationPermission.deniedForever) {
    throw Exception('location denied');
  }
  return Geolocator.getCurrentPosition(
      locationSettings:
          const LocationSettings(accuracy: LocationAccuracy.medium));
}

/// Fetches today's prayer times ("HH:mm") from the Aladhan API (method 4 = Umm al-Qura),
/// and caches them for today so alerts keep working after the app restarts.
Future<Map<String, String>> fetchPrayerTimes() async {
  final pos = await currentPosition();
  final prefs = await SharedPreferences.getInstance();
  final method = prefs.getInt('prayer_method') ?? 4;
  final school = prefs.getInt('prayer_madhhab') ?? 0;
  final now = DateTime.now();
  final date = '${_two(now.day)}-${_two(now.month)}-${now.year}';
  final uri = Uri.parse(
    'https://api.aladhan.com/v1/timings/$date?latitude=${pos.latitude}&longitude=${pos.longitude}&method=$method&school=$school',
  );
  final res = await http.get(uri).timeout(const Duration(seconds: 20));
  if (res.statusCode != 200) throw Exception('HTTP ${res.statusCode}');
  final responseData = json.decode(res.body)['data'] as Map<String, dynamic>;
  final timings = responseData['timings'] as Map<String, dynamic>;
  final out = <String, String>{};
  for (final k in prayerKeys) {
    out[k] = (timings[k] as String).split(' ').first;
  }
  final nextKey = _nextPrayerKey(out, now);
  await HomeWidgetSync.updatePrayerTimes(
    next: 'القادمة: ${prayerLabel(nextKey, false)} ${out[nextKey]}',
    times: {
      'fajr': 'الفجر\n${out['Fajr']}',
      'dhuhr': 'الظهر\n${out['Dhuhr']}',
      'asr': 'العصر\n${out['Asr']}',
      'maghrib': 'المغرب\n${out['Maghrib']}',
      'isha': 'العشاء\n${out['Isha']}',
    },
  );
  await prefs.setString('prayer_day', _dayKey(now));
  final dates = responseData['date'] as Map<String, dynamic>;
  final gregorian = dates['gregorian'] as Map<String, dynamic>;
  final hijri = dates['hijri'] as Map<String, dynamic>;
  final gregorianMonth = gregorian['month'] as Map<String, dynamic>;
  final hijriMonth = hijri['month'] as Map<String, dynamic>;
  await prefs.setString('prayer_gregorian_date',
      '${gregorian['day']} ${gregorianMonth['en']} ${gregorian['year']}');
  await prefs.setString('prayer_hijri_date',
      '${hijri['day']} ${hijriMonth['ar']} ${hijri['year']} هـ');
  for (final k in prayerKeys) {
    await prefs.setString('prayer_$k', out[k]!);
  }
  return out;
}

String _nextPrayerKey(Map<String, String> times, DateTime now) {
  final current = now.hour * 60 + now.minute;
  for (final key in prayerKeys) {
    final parts = times[key]!.split(':');
    final minutes = int.parse(parts[0]) * 60 + int.parse(parts[1]);
    if (minutes >= current) return key;
  }
  return prayerKeys.first;
}

Future<(String?, String?)> cachedPrayerDates() async {
  final prefs = await SharedPreferences.getInstance();
  if (prefs.getString('prayer_day') != _dayKey(DateTime.now())) {
    return (null, null);
  }
  return (
    prefs.getString('prayer_hijri_date'),
    prefs.getString('prayer_gregorian_date'),
  );
}

/// Times cached for today, or null if none were fetched today.
Future<Map<String, String>?> cachedPrayerTimes() async {
  final prefs = await SharedPreferences.getInstance();
  if (prefs.getString('prayer_day') != _dayKey(DateTime.now())) return null;
  final out = <String, String>{};
  for (final k in prayerKeys) {
    final v = prefs.getString('prayer_$k');
    if (v == null) return null;
    out[k] = v;
  }
  return out;
}

/// Schedules one notification per prayer at the given times.
Future<void> schedulePrayerAlerts(
    Map<String, String> times, bool english) async {
  final items = <(String, String, int, int)>[];
  for (final k in prayerKeys) {
    final parts = times[k]!.split(':');
    final label = prayerLabel(k, english);
    items.add((
      english ? 'Prayer time' : 'وقت الصلاة',
      english ? 'Time for $label prayer' : 'حان وقت صلاة $label',
      int.parse(parts[0]),
      int.parse(parts[1]),
    ));
  }
  await WirdNotifications.schedulePrayers(items);
}
