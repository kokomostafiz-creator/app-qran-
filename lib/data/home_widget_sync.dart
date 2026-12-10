import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'khatma.dart';
import 'quran_repository.dart';

class HomeWidgetSync {
  HomeWidgetSync._();

  static const _channel = MethodChannel('quran_app/home_widget');

  static Future<void> update(
    int page, {
    bool? darkMode,
    bool? amoled,
  }) async {
    try {
      final repo = QuranRepository.instance;
      final safePage = page.clamp(1, repo.pages.length).toInt();
      final surahId = repo.pages[safePage - 1].verses.first.surah;
      final plan = await Khatma.load();
      final data = <String, Object>{
        'page': safePage,
        'surah': repo.surahs[surahId - 1].name,
        'progress': plan?.readPages.length ?? 0,
        'khatmaActive': plan != null,
      };
      if (darkMode != null) data['darkMode'] = darkMode;
      if (amoled != null) data['amoled'] = amoled;
      await _channel.invokeMethod<void>('update', data);
    } on PlatformException catch (error) {
      // Widget support is Android-only; an update failure must not affect reading.
      debugPrint('Home widget update failed: ${error.message}');
    } on MissingPluginException {
      // The app may be running on a platform without an Android home widget.
    }
  }

  static Future<void> updatePrayerTimes({
    required String next,
    required Map<String, String> times,
  }) async {
    try {
      await _channel.invokeMethod<void>('updatePrayer', {
        'next': next,
        ...times,
      });
    } on PlatformException catch (error) {
      debugPrint('Prayer widget update failed: ${error.message}');
    } on MissingPluginException {
      // Android-only widget.
    }
  }
}
