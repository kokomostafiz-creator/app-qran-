import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'theme/app_theme.dart';

enum AppLanguage { arabic, english }

enum MushafPageColor { warm, white, black, ivoryPaper, texturedPaper, charcoal }

/// User settings and reading progress, stored locally and optionally synced.
class AppSettings extends ChangeNotifier {
  AppSettings._(this._prefs);

  static const _kFontSize = 'font_size';
  static const _kDarkMode = 'dark_mode';
  static const _kAmoled = 'amoled';
  static const _kAccentColorIndex = 'accent_color_index';
  static const _kMuezzin = 'muezzin';
  static const _kTextFont = 'text_font';
  static const _kLanguage = 'language';
  static const _kLastPage = 'last_page';
  static const _kBookmark = 'bookmark_page';
  static const _kBookmarks = 'bookmarks_list';
  static const _kReciter = 'reciter';
  static const _kWird = 'wird_days';
  static const _kReminder = 'wird_reminder';
  static const _kReminderHour = 'reminder_hour';
  static const _kReminderMinute = 'reminder_minute';
  static const _kNotificationPermissionPrompted =
      'notification_permission_prompted';
  static const _kOnboardingSeen = 'onboarding_seen';
  static const _kMushafPageColor = 'mushaf_page_color';
  static const _kMushafToolbarAutoHide = 'mushaf_toolbar_auto_hide';
  static const _kMushafTextMode = 'mushaf_text_mode';
  static const _kUserName = 'user_name';
  static const _kPrayerMethod = 'prayer_method';
  static const _kPrayerMadhhab = 'prayer_madhhab';
  static const _kAudioSurah = 'audio_surah';
  static const _kAudioAyah = 'audio_ayah';
  static const _kAudioPage = 'audio_page';

  static const double minFontSize = 16;
  static const double maxFontSize = 40;
  static const double defaultFontSize = 22;

  final SharedPreferences _prefs;
  void Function()? onSyncChange;

  static Future<AppSettings> load() async {
    final prefs = await SharedPreferences.getInstance();
    return AppSettings._(prefs);
  }

  double get fontSize => _prefs.getDouble(_kFontSize) ?? defaultFontSize;
  bool get darkMode => _prefs.getBool(_kDarkMode) ?? false;
  bool get amoled => _prefs.getBool(_kAmoled) ?? false;
  int get accentColorIndex {
    final idx = _prefs.getInt(_kAccentColorIndex) ?? 0;
    return idx.clamp(0, AppColors.accentPresets.length - 1);
  }

  Color get accentColor => AppColors.accentPresets[accentColorIndex];

  Future<void> setAccentColorIndex(int index) async {
    final clamped = index.clamp(0, AppColors.accentPresets.length - 1);
    await _prefs.setInt(_kAccentColorIndex, clamped);
    notifyListeners();
  }

  bool get muezzinOn => _prefs.getBool(_kMuezzin) ?? false;
  bool get notificationPermissionPrompted =>
      _prefs.getBool(_kNotificationPermissionPrompted) ?? false;
  bool get onboardingSeen => _prefs.getBool(_kOnboardingSeen) ?? false;

  Future<void> markOnboardingSeen() async {
    await _prefs.setBool(_kOnboardingSeen, true);
    notifyListeners();
  }
  MushafPageColor get mushafPageColor {
    final value = _prefs.getString(_kMushafPageColor);
    return MushafPageColor.values.firstWhere(
      (color) => color.name == value,
      orElse: () => MushafPageColor.warm,
    );
  }

  bool get mushafToolbarAutoHide =>
      _prefs.getBool(_kMushafToolbarAutoHide) ?? false;
  bool get mushafTextMode => _prefs.getBool(_kMushafTextMode) ?? false;

  Future<void> setMushafPageColor(MushafPageColor value) async {
    await _prefs.setString(_kMushafPageColor, value.name);
    notifyListeners();
  }

  Future<void> setMushafToolbarAutoHide(bool value) async {
    await _prefs.setBool(_kMushafToolbarAutoHide, value);
    notifyListeners();
  }

  Future<void> setMushafTextMode(bool value) async {
    await _prefs.setBool(_kMushafTextMode, value);
    notifyListeners();
  }

  /// Records that the first-launch notification permission prompt was shown.
  Future<void> markNotificationPermissionPrompted() async {
    await _prefs.setBool(_kNotificationPermissionPrompted, true);
  }

  /// 'amiri', 'plex' (IBM Plex Arabic), 'tajawal' or 'cairo'. Used for tafsir and recitation text.
  String get textFont => _prefs.getString(_kTextFont) ?? 'amiri';
  String get quranFontFamily {
    switch (textFont) {
      case 'plex':
        return 'IBMPlexArabic';
      case 'tajawal':
        return 'Tajawal';
      case 'cairo':
        return 'Cairo';
      default:
        return 'Amiri';
    }
  }

  Future<void> setTextFont(String value) async {
    await _prefs.setString(_kTextFont, value);
    notifyListeners();
  }

  Future<void> setMuezzin(bool value) async {
    await _prefs.setBool(_kMuezzin, value);
    notifyListeners();
  }

  AppLanguage get language {
    final code = _prefs.getString(_kLanguage);
    return code == 'en' ? AppLanguage.english : AppLanguage.arabic;
  }

  bool get isEnglish => language == AppLanguage.english;

  int get lastPage => _prefs.getInt(_kLastPage) ?? 1;
  int? get bookmarkPage => _prefs.getInt(_kBookmark);
  String get reciterId => _prefs.getString(_kReciter) ?? 'alafasy';
  String get userName => _prefs.getString(_kUserName) ?? '';
  int get prayerMethod => _prefs.getInt(_kPrayerMethod) ?? 4;
  int get prayerMadhhab => _prefs.getInt(_kPrayerMadhhab) ?? 0; // 0 = Shafi
  int? get audioSurah => _prefs.getInt(_kAudioSurah);
  int? get audioAyah => _prefs.getInt(_kAudioAyah);
  int? get audioPage => _prefs.getInt(_kAudioPage);

  Future<void> setFontSize(double value) async {
    final clamped = value.clamp(minFontSize, maxFontSize).toDouble();
    await _prefs.setDouble(_kFontSize, clamped);
    notifyListeners();
  }

  Future<void> setDarkMode(bool value) async {
    await _prefs.setBool(_kDarkMode, value);
    notifyListeners();
  }

  Future<void> setAmoled(bool value) async {
    await _prefs.setBool(_kAmoled, value);
    notifyListeners();
  }

  Future<void> setLanguage(AppLanguage value) async {
    await _prefs.setString(
        _kLanguage, value == AppLanguage.english ? 'en' : 'ar');
    notifyListeners();
  }

  /// Saves the page the user is on. Does not notify, so reading does not rebuild the app.
  Future<void> setLastPage(int page) async {
    await _prefs.setInt(_kLastPage, page);
    onSyncChange?.call();
  }

  Future<void> setReciter(String id) async {
    await _prefs.setString(_kReciter, id);
    notifyListeners();
  }

  Future<void> setUserName(String value) async {
    final name = value.trim();
    if (name.isEmpty) {
      await _prefs.remove(_kUserName);
    } else {
      await _prefs.setString(_kUserName, name);
    }
    notifyListeners();
  }

  Future<void> setPrayerSettings({int? method, int? madhhab}) async {
    if (method != null) await _prefs.setInt(_kPrayerMethod, method);
    if (madhhab != null) await _prefs.setInt(_kPrayerMadhhab, madhhab);
    notifyListeners();
  }

  Future<void> setAudioPosition({
    required int surah,
    required int ayah,
    required int page,
  }) async {
    await _prefs.setInt(_kAudioSurah, surah);
    await _prefs.setInt(_kAudioAyah, ayah);
    await _prefs.setInt(_kAudioPage, page);
  }

  // ---- Bookmarks: a list of mushaf pages ----

  List<int> get bookmarks {
    final raw = _prefs.getStringList(_kBookmarks) ?? const [];
    final pages = raw.map(int.parse).toSet().toList()..sort();
    return pages;
  }

  bool isBookmarked(int page) => bookmarks.contains(page);

  /// Adds a bookmark on [page] and remembers it as the last bookmark.
  Future<void> setBookmark(int page) async {
    final pages = bookmarks.toSet()..add(page);
    await _prefs.setStringList(_kBookmarks, pages.map((p) => '$p').toList());
    await _prefs.setInt(_kBookmark, page);
    notifyListeners();
  }

  Future<void> removeBookmark(int page) async {
    final pages = bookmarks.toSet()..remove(page);
    await _prefs.setStringList(_kBookmarks, pages.map((p) => '$p').toList());
    notifyListeners();
  }

  // ---- Daily wird: one "done" mark per calendar day ----

  static String _dayKey(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  List<String> get _wirdDays => _prefs.getStringList(_kWird) ?? const [];

  bool get wirdDoneToday => _wirdDays.contains(_dayKey(DateTime.now()));

  /// Days with the wird done, newest first.
  List<DateTime> get wirdHistory {
    final days = _wirdDays.map((s) {
      final parts = s.split('-');
      return DateTime(
          int.parse(parts[0]), int.parse(parts[1]), int.parse(parts[2]));
    }).toList()
      ..sort((a, b) => b.compareTo(a));
    return days;
  }

  /// Stable date keys used when synchronizing the daily wird.
  List<String> get wirdDayKeys => List<String>.from(_wirdDays);

  /// Serializable settings and reading state used by the cloud sync layer.
  Map<String, Object?> get syncState => {
        'fontSize': fontSize,
        'darkMode': darkMode,
        'amoled': amoled,
        'accentColorIndex': accentColorIndex,
        'muezzinOn': muezzinOn,
        'textFont': textFont,
        'language': language == AppLanguage.english ? 'en' : 'ar',
        'lastPage': lastPage,
        'bookmarkPage': bookmarkPage,
        'bookmarks': bookmarks,
        'reciterId': reciterId,
        'userName': userName,
        'prayerMethod': prayerMethod,
        'prayerMadhhab': prayerMadhhab,
        'audioSurah': audioSurah,
        'audioAyah': audioAyah,
        'audioPage': audioPage,
        'wirdDays': wirdDayKeys,
        'reminderOn': reminderOn,
        'reminderHour': reminderHour,
        'reminderMinute': reminderMinute,
        'mushafPageColor': mushafPageColor.name,
        'mushafToolbarAutoHide': mushafToolbarAutoHide,
        'mushafTextMode': mushafTextMode,
      };

  /// Applies the cloud-backed subset of settings to local storage.
  Future<void> applyCloudState(Map<String, dynamic> state) async {
    final fontSize = state['fontSize'];
    if (fontSize is num) await _prefs.setDouble(_kFontSize, fontSize.toDouble());
    if (state['darkMode'] is bool) {
      await _prefs.setBool(_kDarkMode, state['darkMode'] as bool);
    }
    if (state['amoled'] is bool) {
      await _prefs.setBool(_kAmoled, state['amoled'] as bool);
    }
    final accentIdx = state['accentColorIndex'];
    if (accentIdx is num) {
      await _prefs.setInt(
          _kAccentColorIndex,
          accentIdx.toInt().clamp(0, AppColors.accentPresets.length - 1));
    }
    if (state['muezzinOn'] is bool) {
      await _prefs.setBool(_kMuezzin, state['muezzinOn'] as bool);
    }
    if (state['textFont'] is String) {
      await _prefs.setString(_kTextFont, state['textFont'] as String);
    }
    if (state['language'] is String) {
      await _prefs.setString(_kLanguage, state['language'] as String);
    }
    if (state['reciterId'] is String) {
      await _prefs.setString(_kReciter, state['reciterId'] as String);
    }
    if (state['userName'] is String) {
      final name = (state['userName'] as String).trim();
      if (name.isEmpty) {
        await _prefs.remove(_kUserName);
      } else {
        await _prefs.setString(_kUserName, name);
      }
    }
    final prayerMethod = state['prayerMethod'];
    if (prayerMethod is num) await _prefs.setInt(_kPrayerMethod, prayerMethod.toInt());
    final prayerMadhhab = state['prayerMadhhab'];
    if (prayerMadhhab is num) {
      await _prefs.setInt(_kPrayerMadhhab, prayerMadhhab.toInt());
    }
    final audioSurah = state['audioSurah'];
    if (audioSurah is num) await _prefs.setInt(_kAudioSurah, audioSurah.toInt());
    final audioAyah = state['audioAyah'];
    if (audioAyah is num) await _prefs.setInt(_kAudioAyah, audioAyah.toInt());
    final audioPage = state['audioPage'];
    if (audioPage is num) await _prefs.setInt(_kAudioPage, audioPage.toInt());
    if (state['reminderOn'] is bool) {
      await _prefs.setBool(_kReminder, state['reminderOn'] as bool);
    }
    final reminderHour = state['reminderHour'];
    if (reminderHour is num) await _prefs.setInt(_kReminderHour, reminderHour.toInt());
    final reminderMinute = state['reminderMinute'];
    if (reminderMinute is num) {
      await _prefs.setInt(_kReminderMinute, reminderMinute.toInt());
    }
    if (state['mushafPageColor'] is String) {
      await _prefs.setString(_kMushafPageColor, state['mushafPageColor'] as String);
    }
    if (state['mushafToolbarAutoHide'] is bool) {
      await _prefs.setBool(
          _kMushafToolbarAutoHide, state['mushafToolbarAutoHide'] as bool);
    }
    if (state['mushafTextMode'] is bool) {
      await _prefs.setBool(_kMushafTextMode, state['mushafTextMode'] as bool);
    }
    final page = state['lastPage'];
    if (page is int) await _prefs.setInt(_kLastPage, page);

    final bookmark = state['bookmarkPage'];
    if (bookmark is int) await _prefs.setInt(_kBookmark, bookmark);

    final bookmarks = state['bookmarks'];
    if (bookmarks is List) {
      await _prefs.setStringList(
        _kBookmarks,
        bookmarks.whereType<num>().map((p) => p.toInt().toString()).toList(),
      );
    }

    final wirdDays = state['wirdDays'];
    if (wirdDays is List) {
      await _prefs.setStringList(
        _kWird,
        wirdDays.whereType<String>().toList(),
      );
    }
    notifyListeners();
  }

  /// Consecutive days with the wird done. If today is not done yet, the streak still counts from yesterday.
  int get wirdStreak {
    final days = _wirdDays.toSet();
    var day = DateTime.now();
    if (!days.contains(_dayKey(day))) {
      day = day.subtract(const Duration(days: 1));
    }
    var count = 0;
    while (days.contains(_dayKey(day))) {
      count++;
      day = day.subtract(const Duration(days: 1));
    }
    return count;
  }

  Future<void> markWirdToday() async {
    final days = _wirdDays.toSet()..add(_dayKey(DateTime.now()));
    final sorted = days.toList()..sort();
    // Keep the last ~2 years only.
    final trimmed =
        sorted.length > 730 ? sorted.sublist(sorted.length - 730) : sorted;
    await _prefs.setStringList(_kWird, trimmed);
    notifyListeners();
  }

  // ---- Daily reminder ----

  bool get reminderOn => _prefs.getBool(_kReminder) ?? false;
  int get reminderHour => _prefs.getInt(_kReminderHour) ?? 20;
  int get reminderMinute => _prefs.getInt(_kReminderMinute) ?? 0;

  Future<void> setReminder({required bool on, int? hour, int? minute}) async {
    await _prefs.setBool(_kReminder, on);
    if (hour != null) await _prefs.setInt(_kReminderHour, hour);
    if (minute != null) await _prefs.setInt(_kReminderMinute, minute);
    notifyListeners();
  }

  /// Use with [SettingsScope] so any widget can read settings.
  static AppSettings of(BuildContext context) => SettingsScope.of(context);
}

/// Makes the settings reachable from any screen, and rebuilds dependents on change.
class SettingsScope extends InheritedNotifier<AppSettings> {
  const SettingsScope(
      {super.key, required AppSettings settings, required super.child})
      : super(notifier: settings);

  static AppSettings of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<SettingsScope>();
    assert(scope != null, 'SettingsScope not found above this context');
    return scope!.notifier!;
  }
}
