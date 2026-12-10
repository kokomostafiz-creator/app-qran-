import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// Daily wird reminder. Uses one fixed notification id.
class WirdNotifications {
  WirdNotifications._();

  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  static const int _wirdId = 1;
  // Channel ids are versioned: Android keeps a channel's sound from the first time it is created,
  // so changing the id gives every user a fresh channel with sound on.
  static const String _channelId = 'wird_reminder_v2';

  static Future<void> init() async {
    tzdata.initializeTimeZones();
    try {
      // Newer flutter_timezone versions return an object with an `identifier`; older ones return a String.
      final dynamic info = await FlutterTimezone.getLocalTimezone();
      final String name = info is String ? info : (info.identifier as String);
      tz.setLocalLocation(tz.getLocation(name));
    } catch (_) {
      // Falls back to UTC if the device timezone cannot be read.
    }
    const settings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
    );
    await _plugin.initialize(settings);
    await createChannels();
  }

  /// Asks Android 13+ for permission. Returns true if notifications are allowed.
  static Future<bool> requestPermission() async {
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    return (await android?.requestNotificationsPermission()) ?? false;
  }

  static Future<void> scheduleDaily({
    required int hour,
    required int minute,
    required String title,
    required String body,
  }) async {
    await _plugin.cancel(_wirdId);
    final now = tz.TZDateTime.now(tz.local);
    var when =
        tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);
    if (when.isBefore(now)) when = when.add(const Duration(days: 1));

    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        _channelId,
        'Daily wird',
        channelDescription: 'Reminder for the daily Quran wird',
        importance: Importance.high,
        priority: Priority.high,
        playSound: true,
        enableVibration: true,
      ),
    );

    await _plugin.zonedSchedule(
      _wirdId,
      title,
      body,
      when,
      details,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  static Future<void> cancel() => _plugin.cancel(_wirdId);

  // ---- Prayer alerts (muezzin): one daily alert per prayer, ids 10..14 ----

  static const String _prayerChannel = 'prayer_times_v2';
  // This channel was versioned because Android locks a channel's sound after creation.
  static const String _azkarChannel = 'azkar_sound_v3';
  static const int _prayerBaseId = 10;
  static const int _azkarBaseId = 200;
  static const int _azkarMaxCount = 60;

  /// Creates the channels. The azkar channel uses res/raw/salli_ala_muhammad.mp3 as its sound.
  static Future<void> createChannels() async {
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    // Remove the channels from the earlier versions (they may have been created silent).
    for (final old in ['wird_reminder', 'prayer_times', 'azkar_sound']) {
      await android?.deleteNotificationChannel(old);
    }
    await android?.createNotificationChannel(
      AndroidNotificationChannel(
        _channelId,
        'Daily wird',
        description: 'Reminder for the daily Quran wird',
        importance: Importance.high,
        playSound: true,
        enableVibration: true,
      ),
    );
    await android?.createNotificationChannel(
      AndroidNotificationChannel(
        _prayerChannel,
        'Prayer times',
        description: 'Prayer time alerts',
        importance: Importance.high,
        playSound: true,
        enableVibration: true,
      ),
    );
    await android?.createNotificationChannel(
      AndroidNotificationChannel(
        _azkarChannel,
        'Azkar',
        description: 'Periodic azkar reminders',
        importance: Importance.high,
        playSound: true,
        enableVibration: true,
        sound: RawResourceAndroidNotificationSound('salli_ala_muhammad'),
      ),
    );
  }

  /// [prayers] is a list of (title, body, hour, minute), one per prayer.
  static Future<void> schedulePrayers(
      List<(String, String, int, int)> prayers) async {
    await cancelPrayers();
    final now = tz.TZDateTime.now(tz.local);
    for (var i = 0; i < prayers.length; i++) {
      final (title, body, hour, minute) = prayers[i];
      var when =
          tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);
      if (when.isBefore(now)) when = when.add(const Duration(days: 1));
      await _plugin.zonedSchedule(
        _prayerBaseId + i,
        title,
        body,
        when,
        const NotificationDetails(
          android: AndroidNotificationDetails(
            _prayerChannel,
            'Prayer times',
            importance: Importance.high,
            priority: Priority.high,
            playSound: true,
            enableVibration: true,
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: DateTimeComponents.time,
      );
    }
  }

  static Future<void> cancelPrayers() async {
    for (var i = 0; i < 5; i++) {
      await _plugin.cancel(_prayerBaseId + i);
    }
  }

  // ---- Periodic azkar: [count] reminders, one every [everyMinutes] minutes, starting now ----

  static Future<void> cancelAzkar() async {
    for (var i = 0; i < _azkarMaxCount; i++) {
      await _plugin.cancel(_azkarBaseId + i);
    }
  }

  static Future<void> scheduleAzkar({
    required String title,
    required String text,
    required int everyMinutes,
    required int count,
  }) async {
    await cancelAzkar();
    final now = tz.TZDateTime.now(tz.local);
    final total = count > _azkarMaxCount ? _azkarMaxCount : count;
    for (var k = 1; k <= total; k++) {
      await _plugin.zonedSchedule(
        _azkarBaseId + k - 1,
        title,
        text,
        now.add(Duration(minutes: everyMinutes * k)),
        const NotificationDetails(
          android: AndroidNotificationDetails(
            _azkarChannel,
            'Azkar',
            importance: Importance.high,
            priority: Priority.high,
            playSound: true,
            enableVibration: true,
            sound: RawResourceAndroidNotificationSound('salli_ala_muhammad'),
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
      );
    }
  }
}
