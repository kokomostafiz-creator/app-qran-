import 'dart:async';

import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:just_audio_background/just_audio_background.dart';

import 'app_settings.dart';
import 'data/prayer.dart';
import 'data/home_widget_sync.dart';
import 'data/quran_repository.dart';
import 'notifications.dart';
import 'services/account_service.dart';
import 'screens/activity_screen.dart';
import 'screens/azkar_screen.dart';
import 'screens/focus_screen.dart';
import 'screens/home_screen.dart';
import 'screens/khatma_screen.dart';
import 'screens/main_shell_screen.dart';
import 'screens/mushaf_screen.dart';
import 'screens/onboarding_screen.dart';
import 'screens/radio_screen.dart';
import 'theme/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Firebase configuration is supplied by FlutterFire for each target.
  // Keep startup resilient while the app is used locally or offline.
  try {
    await Firebase.initializeApp();
  } catch (e, st) {
    debugPrint('Firebase initialization skipped: $e\n$st');
  }
  try {
    await JustAudioBackground.init(
      androidNotificationChannelId: 'quran_app.audio',
      androidNotificationChannelName: 'Quran recitation',
      androidNotificationOngoing: true,
      androidStopForegroundOnPause: false,
    );
  } catch (e, st) {
    debugPrint('Audio background setup skipped: $e\n$st');
  }
  final settings = await AppSettings.load();
  AccountService.instance.attach(settings);
  if (Firebase.apps.isNotEmpty && AccountService.instance.currentUser != null) {
    unawaited(AccountService.instance.syncLocalSettings(settings).catchError((_) {}));
  }
  await QuranRepository.load();
  await HomeWidgetSync.update(settings.lastPage,
      darkMode: settings.darkMode, amoled: settings.amoled);
  // Notifications must never stop the app from opening.
  try {
    await WirdNotifications.init();
    if (settings.reminderOn) {
      await WirdNotifications.scheduleDaily(
        hour: settings.reminderHour,
        minute: settings.reminderMinute,
        title: settings.isEnglish ? 'Your daily wird' : 'وردك اليومي',
        body: settings.isEnglish
            ? 'Time for your daily Quran wird'
            : 'حان وقت وردك اليومي من القرآن',
      );
    }
    if (settings.muezzinOn) {
      final cached = await cachedPrayerTimes();
      if (cached != null) {
        await schedulePrayerAlerts(cached, settings.isEnglish);
      }
    }
  } catch (e, st) {
    debugPrint('Notifications setup failed: $e\n$st');
  }
  runApp(QuranApp(settings: settings));
  if (!settings.notificationPermissionPrompted) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_requestNotificationPermissionOnFirstLaunch(settings));
    });
  }
}

Future<void> _requestNotificationPermissionOnFirstLaunch(
    AppSettings settings) async {
  await settings.markNotificationPermissionPrompted();
  try {
    await WirdNotifications.requestPermission();
  } catch (e, st) {
    debugPrint('Notification permission request failed: $e\n$st');
  }
}

class QuranApp extends StatelessWidget {
  const QuranApp({super.key, required this.settings});

  final AppSettings settings;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: settings,
      builder: (context, _) {
        final isArabic = settings.language == AppLanguage.arabic;
        return MaterialApp(
          title: isArabic ? 'القرآن الكريم' : 'Quran',
          debugShowCheckedModeBanner: false,
          themeMode: settings.darkMode ? ThemeMode.dark : ThemeMode.light,
          theme: appTheme(dark: false, accent: settings.accentColor),
          darkTheme: appTheme(
            dark: true,
            amoled: settings.amoled,
            accent: settings.accentColor,
          ),
          builder: (context, child) => SettingsScope(
            settings: settings,
            child: Directionality(
              textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
              child: child!,
            ),
          ),
          home: settings.onboardingSeen
              ? MainShellScreen(
                  initialIndex: 5,
                  pages: [
                    const FocusScreen(),
                    const ActivityScreen(),
                    const KhatmaScreen(),
                    const RadioScreen(),
                    const AzkarScreen(),
                    HomeScreen(settings: settings, embeddedInShell: true),
                  ],
                )
              : OnboardingScreen(
                  settings: settings,
                  onFinished: () {},
                ),
          routes: <String, WidgetBuilder>{
            '/widget_mushaf': (_) =>
                MushafScreen(initialPage: settings.lastPage),
          },
        );
      },
    );
  }
}
