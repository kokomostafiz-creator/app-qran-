import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:just_audio/just_audio.dart';

import '../app_settings.dart';
import '../notifications.dart';
import '../theme/app_theme.dart';

/// (Arabic text, English text, has an in-app recording)
const _adhkar = <(String, String, bool)>[
  ('صَلِّ عَلَى مُحَمَّدٍ ﷺ', 'Pray upon the Prophet ﷺ', true),
  ('سُبْحَانَ اللَّهِ وَبِحَمْدِهِ', 'Glory be to Allah and praise Him', false),
  ('لَا إِلَٰهَ إِلَّا اللَّهُ', 'There is no god but Allah', false),
  ('أَسْتَغْفِرُ اللَّهَ', 'I seek the forgiveness of Allah', false),
  ('الْحَمْدُ لِلَّهِ', 'Praise be to Allah', false),
  ('اللَّهُ أَكْبَرُ', 'Allah is the Greatest', false),
  (
    'الْحَمْدُ لِلَّهِ الَّذِي أَحْيَانَا بَعْدَ مَا أَمَاتَنَا، وَإِلَيْهِ النُّشُورُ',
    'Praise be to Allah who gave us life after causing us to die, and to Him is the resurrection',
    false
  ),
  (
    'الْحَمْدُ لِلَّهِ الَّذِي عَافَانِي فِي جَسَدِي، وَرَدَّ عَلَيَّ رُوحِي، وَأَذِنَ لِي بِذِكْرِهِ',
    'Praise be to Allah who restored my body and soul and allowed me to remember Him',
    false
  ),
];

const _azkarVoice = MethodChannel('quran_app/azkar_voice');

/// Periodic azkar: pick a dhikr, an interval and a count. Each reminder is a notification.
class AzkarTimerScreen extends StatefulWidget {
  const AzkarTimerScreen({super.key});

  @override
  State<AzkarTimerScreen> createState() => _AzkarTimerScreenState();
}

class _AzkarTimerScreenState extends State<AzkarTimerScreen> {
  final AudioPlayer _player = AudioPlayer();
  int _choice = 0;
  double _minutes = 30;
  double _count = 10;
  bool _active = false;
  bool _speaking = false;

  @override
  void initState() {
    super.initState();
    _azkarVoice.setMethodCallHandler((call) async {
      if (call.method == 'completed' && mounted) {
        setState(() => _speaking = false);
      }
    });
  }

  @override
  void dispose() {
    unawaited(_azkarVoice.invokeMethod<void>('stop'));
    _player.dispose();
    super.dispose();
  }

  Future<void> _start(bool english) async {
    final allowed = await WirdNotifications.requestPermission();
    if (!allowed) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text(english
                  ? 'Notifications are not allowed.'
                  : 'الإشعارات غير مسموحة.')),
        );
      }
      return;
    }
    final dhikr = _adhkar[_choice];
    try {
      await WirdNotifications.scheduleAzkar(
        title: english ? 'Azkar' : 'ذكر',
        text: english ? dhikr.$2 : dhikr.$1,
        everyMinutes: _minutes.round(),
        count: _count.round(),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text(english
                  ? 'Could not start the timer: $e'
                  : 'تعذّر تشغيل المؤقت: $e')),
        );
      }
      return;
    }
    if (mounted) {
      setState(() => _active = true);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(english
              ? '${_count.round()} reminders, every ${_minutes.round()} minutes'
              : 'تم ضبط ${_count.round()} تذكيرة، كل ${_minutes.round()} دقيقة'),
        ),
      );
    }
  }

  Future<void> _stop(bool english) async {
    await WirdNotifications.cancelAzkar();
    if (mounted) {
      setState(() => _active = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(english ? 'Timer stopped' : 'تم إيقاف المؤقت')),
      );
    }
  }

  Future<void> _playNow(bool english) async {
    try {
      if (_adhkar[_choice].$3) {
        await _azkarVoice.invokeMethod<void>('stop');
        await _player.setAsset('assets/audio/salli_ala_muhammad.mp3');
        await _player.seek(Duration.zero);
        await _player.play();
      } else {
        await _player.stop();
        await _azkarVoice.invokeMethod<void>('speak', _adhkar[_choice].$1);
        if (mounted) setState(() => _speaking = true);
      }
    } on PlatformException catch (error) {
      if (!mounted) return;
      final noArabicVoice = error.code == 'azkar_tts_unavailable';
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(noArabicVoice
            ? (english
                ? 'Install an Arabic speech voice in your phone settings.'
                : 'ثبّت صوتًا عربيًا من إعدادات تحويل النص إلى كلام في الهاتف.')
            : (english ? 'Could not play this dhikr.' : 'تعذّر تشغيل الذكر.')),
      ));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content:
            Text(english ? 'Could not play this dhikr.' : 'تعذّر تشغيل الذكر.'),
      ));
    }
  }

  Future<void> _stopPlayback() async {
    await _player.stop();
    await _azkarVoice.invokeMethod<void>('stop');
    if (mounted) setState(() => _speaking = false);
  }

  @override
  Widget build(BuildContext context) {
    final settings = SettingsScope.of(context);
    final english = settings.isEnglish;
    const gold = AppColors.gold;
    final dhikr = _adhkar[_choice];

    return Scaffold(
      appBar: AppBar(title: Text(english ? 'Azkar timer' : 'مؤقت الأذكار')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Text(
                    english ? dhikr.$2 : dhikr.$1,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        fontFamily: 'Amiri',
                        fontSize: 26,
                        fontWeight: FontWeight.bold,
                        color: AppColors.gold),
                  ),
                  const SizedBox(height: 12),
                  DropdownButton<int>(
                    value: _choice,
                    isExpanded: true,
                    items: [
                      for (var i = 0; i < _adhkar.length; i++)
                        DropdownMenuItem(
                            value: i,
                            child:
                                Text(english ? _adhkar[i].$2 : _adhkar[i].$1)),
                    ],
                    onChanged: (v) {
                      unawaited(_stopPlayback());
                      setState(() => _choice = v ?? 0);
                    },
                  ),
                ],
              ),
            ),
          ),
          Card(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    english
                        ? 'Every ${_minutes.round()} minutes'
                        : 'كل ${_minutes.round()} دقيقة',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  Slider(
                    min: 1,
                    max: 120,
                    divisions: 119,
                    value: _minutes,
                    onChanged: (v) => setState(() => _minutes = v),
                  ),
                  Text(
                    english
                        ? 'Number of times: ${_count.round()}'
                        : 'عدد المرات: ${_count.round()}',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  Slider(
                    min: 1,
                    max: 60,
                    divisions: 59,
                    value: _count,
                    onChanged: (v) => setState(() => _count = v),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          FilledButton(
            style: FilledButton.styleFrom(
                backgroundColor: gold,
                foregroundColor: Theme.of(context).colorScheme.onPrimary,
                minimumSize: const Size(double.infinity, 52)),
            onPressed: () => _start(english),
            child: Text(english ? 'Start timer' : 'تشغيل المؤقت'),
          ),
          const SizedBox(height: 8),
          OutlinedButton(
            style: OutlinedButton.styleFrom(
                minimumSize: const Size(double.infinity, 48)),
            onPressed: _active ? () => _stop(english) : null,
            child: Text(english ? 'Stop timer' : 'إيقاف المؤقت'),
          ),
          const SizedBox(height: 8),
          TextButton.icon(
            onPressed: _speaking ? _stopPlayback : () => _playNow(english),
            icon: Icon(_speaking
                ? Icons.stop_circle_outlined
                : Icons.play_circle_outline),
            label: Text(_speaking
                ? (english ? 'Stop sound' : 'إيقاف الصوت')
                : (english ? 'Play dhikr aloud' : 'تشغيل الذكر بصوت مسموع')),
          ),
        ],
      ),
    );
  }
}
