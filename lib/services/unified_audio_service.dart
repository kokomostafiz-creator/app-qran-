import 'dart:async';
import 'dart:io';
import 'package:audio_session/audio_session.dart';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'package:path_provider/path_provider.dart';

enum PlaybackMode { liveRadio, surahPlaylist }

class RadioStationItem {
  final String id;
  final String name;
  final String category; // original, reciter_radio, tafsir, ruqya
  final String streamUrl;
  final String subtitle;

  const RadioStationItem({
    required this.id,
    required this.name,
    required this.category,
    required this.streamUrl,
    required this.subtitle,
  });
}

/// Unified audio controller handling both Live Radio streams (179 stations,
/// 142 reciter radios, original stations) and On-Demand Reciter Surah playlists.
class UnifiedAudioController extends ChangeNotifier {
  UnifiedAudioController._() {
    _initSession();
  }

  static final UnifiedAudioController instance = UnifiedAudioController._();

  final AudioPlayer _player = AudioPlayer();
  PlaybackMode _mode = PlaybackMode.liveRadio;
  String _title = 'إذاعة القرآن الكريم — القاهرة';
  String _subtitle = 'بث مباشر • ٢٤ ساعة';
  bool _isPlaying = false;
  bool _isBuffering = false;
  Duration? _sleepRemaining;
  Timer? _sleepTimer;

  PlaybackMode get mode => _mode;
  String get title => _title;
  String get subtitle => _subtitle;
  bool get isPlaying => _isPlaying;
  bool get isBuffering => _isBuffering;
  Duration? get sleepRemaining => _sleepRemaining;
  Stream<Duration> get positionStream => _player.positionStream;
  Stream<Duration?> get durationStream => _player.durationStream;

  Future<void> _initSession() async {
    final session = await AudioSession.instance;
    await session.configure(const AudioSessionConfiguration.music());
    _player.playerStateStream.listen((state) {
      _isPlaying = state.playing;
      _isBuffering = state.processingState == ProcessingState.loading ||
          state.processingState == ProcessingState.buffering;
      notifyListeners();
    });
  }

  Future<void> playLiveRadio(RadioStationItem station) async {
    _mode = PlaybackMode.liveRadio;
    _title = station.name;
    _subtitle = '${station.subtitle} • بث مباشر';
    notifyListeners();

    final source = AudioSource.uri(
      Uri.parse(station.streamUrl),
      tag: MediaItem(
        id: station.id,
        album: 'إذاعة القرآن الكريم',
        title: station.name,
        artist: station.subtitle,
      ),
    );

    await _player.setAudioSource(source);
    await _player.play();
  }

  Future<void> playReciterSurah({
    required String reciterId,
    required String reciterName,
    required int surahNumber,
    required String surahName,
    required String remoteUrl,
  }) async {
    _mode = PlaybackMode.surahPlaylist;
    _title = '$reciterName — سورة $surahName';
    _subtitle = 'تلاوة متواصلة • حفص عن عاصم';
    notifyListeners();

    final supportDir = await getApplicationSupportDirectory();
    final padded = surahNumber.toString().padLeft(3, '0');
    final localFile = File('${supportDir.path}/audio/$reciterId/$padded.mp3');

    final uri = await localFile.exists()
        ? Uri.file(localFile.path)
        : Uri.parse(remoteUrl);

    final source = AudioSource.uri(
      uri,
      tag: MediaItem(
        id: '${reciterId}_$padded',
        album: reciterName,
        title: 'سورة $surahName',
        artist: reciterName,
      ),
    );

    await _player.setAudioSource(source);
    await _player.play();
  }

  Future<void> togglePlayPause() async {
    if (_player.playing) {
      await _player.pause();
    } else {
      await _player.play();
    }
  }

  Future<void> setVolume(double volume) => _player.setVolume(volume.clamp(0.0, 1.0));

  void startSleepTimer(Duration duration) {
    _sleepTimer?.cancel();
    _sleepRemaining = duration;
    notifyListeners();

    _sleepTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_sleepRemaining == null) {
        timer.cancel();
        return;
      }
      final next = _sleepRemaining! - const Duration(seconds: 1);
      if (next <= Duration.zero) {
        _sleepRemaining = null;
        timer.cancel();
        _player.pause();
      } else {
        _sleepRemaining = next;
      }
      notifyListeners();
    });
  }

  void cancelSleepTimer() {
    _sleepTimer?.cancel();
    _sleepRemaining = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _sleepTimer?.cancel();
    _player.dispose();
    super.dispose();
  }
}
