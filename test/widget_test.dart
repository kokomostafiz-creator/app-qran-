import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:quran_app/app_settings.dart';
import 'package:quran_app/data/quran_repository.dart';
import 'package:quran_app/main.dart';
import 'package:quran_app/screens/search_screen.dart';
import 'package:quran_app/screens/qibla_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await QuranRepository.load();
  });

  testWidgets('dark mode applies the dark theme across the app',
      (tester) async {
    final settings = await AppSettings.load();
    await tester.pumpWidget(QuranApp(settings: settings));

    expect(Theme.of(tester.element(find.byType(Scaffold).first)).brightness,
        Brightness.light);

    await settings.setDarkMode(true);
    await tester.pumpAndSettle();

    expect(Theme.of(tester.element(find.byType(Scaffold).first)).brightness,
        Brightness.dark);
  });

  test('appearance preferences are saved on the device', () async {
    final settings = await AppSettings.load();

    await settings.setDarkMode(true);
    await settings.setAmoled(true);
    final restored = await AppSettings.load();

    expect(restored.darkMode, isTrue);
    expect(restored.amoled, isTrue);
  });

  test('cloud reading state can be restored into local settings', () async {
    final settings = await AppSettings.load();

    await settings.applyCloudState({
      'darkMode': true,
      'language': 'en',
      'fontSize': 28,
      'lastPage': 42,
      'bookmarkPage': 42,
      'bookmarks': [7, 42],
      'wirdDays': ['2026-12-08'],
    });

    expect(settings.lastPage, 42);
    expect(settings.darkMode, isTrue);
    expect(settings.isEnglish, isTrue);
    expect(settings.fontSize, 28);
    expect(settings.bookmarkPage, 42);
    expect(settings.bookmarks, [7, 42]);
    expect(settings.wirdDayKeys, ['2026-12-08']);
  });

  test('Arabic search normalization ignores tashkeel and common variants', () {
    expect(normalizeArabic('إِنَّ أَكْرَمَكُمْ'), 'ان اكرمكم');
    expect(normalizeArabic('ٱلرَّحْمَٰنُ'), 'الرحمن');
    expect(normalizeArabic('مدرسة'), 'مدرسه');
  });

  test('Qibla bearing returns a normalized compass bearing', () {
    final bearing = qiblaBearing(30.0444, 31.2357); // Cairo
    expect(bearing, closeTo(136, 2));
    expect(qiblaBearing(21.4225, 39.8262), closeTo(0, 0.001));
  });

  test('profile and prayer preferences have safe defaults and persist', () async {
    final settings = await AppSettings.load();

    expect(settings.userName, isEmpty);
    expect(settings.prayerMethod, 4);
    expect(settings.prayerMadhhab, 0);

    await settings.setUserName('أحمد');
    await settings.setPrayerSettings(method: 3, madhhab: 1);

    final restored = await AppSettings.load();
    expect(restored.userName, 'أحمد');
    expect(restored.prayerMethod, 3);
    expect(restored.prayerMadhhab, 1);
  });
}
