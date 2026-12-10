import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:audio_session/audio_session.dart';
import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:scrollable_positioned_list/scrollable_positioned_list.dart';

import '../app_settings.dart';
import '../services/account_service.dart';
import '../services/audio_download_service.dart';
import '../data/activity.dart';
import '../data/quran_repository.dart';
import '../data/reciters.dart';
import '../l10n.dart';

/// What to play: one verse, the verses of a page, or the whole surah.
enum RangeMode { ayah, page, surah }

const _speeds = [1.0, 1.25, 1.5, 2.0];

class _Ref {
  const _Ref(this.verse, this.page);

  final Verse verse;
  final int page;
}

List<_Ref>? _allCache;

List<_Ref> _allRefs() {
  return _allCache ??= [
    for (final p in QuranRepository.instance.pages)
      for (final v in p.verses) _Ref(v, p.number),
  ];
}

String _fmt(Duration d) {
  final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
  final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
  return '$m:$s';
}

/// Recitation screen: the Quran text is shown, the verse being recited is highlighted in light yellow,
/// and the player sits at the bottom of the screen.
class AudioScreen extends StatefulWidget {
  const AudioScreen({
    super.key,
    required this.surahId,
    required this.page,
    required this.startAyah,
    required this.initialMode,
    this.mushafOverlay = false,
    this.onVerseChanged,
  });

  final int surahId;
  final int page;
  final int startAyah;
  final RangeMode initialMode;
  final bool mushafOverlay;
  final void Function(Verse verse, int page)? onVerseChanged;

  @override
  State<AudioScreen> createState() => _AudioScreenState();
}

class _AudioScreenState extends State<AudioScreen> {
  final AudioPlayer _player = AudioPlayer();
  final ItemScrollController _itemScroll = ItemScrollController();
  StreamSubscription<int?>? _indexSub;
  StreamSubscription<PlayerState>? _playbackSub;
  StreamSubscription<PlaybackEvent>? _eventSub;
  final Stopwatch _listeningClock = Stopwatch();
  Timer? _listeningFlushTimer;
  Duration _uncommittedListening = Duration.zero;
  bool _shouldCountListening = false;

  late RangeMode _mode;
  late List<_Ref> _list;
  late Reciter _reciter;
  int _current = 0;
  int _speedIndex = 0;
  bool _failed = false;
  String? _errorDetail;
  int? _resumeAyah;

  @override
  void initState() {
    super.initState();
    final settings =
        context.getInheritedWidgetOfExactType<SettingsScope>()?.notifier;
    _reciter = reciterById(settings?.reciterId ?? 'alafasy');
    if (settings?.audioSurah == widget.surahId) {
      _resumeAyah = settings?.audioAyah;
    }
    _mode = widget.initialMode;
    _list = _buildList();
    _indexSub = _player.currentIndexStream.listen(_onIndex);
    _playbackSub = _player.playerStateStream.listen(_onPlaybackState);
    _eventSub = _player.playbackEventStream.listen(
      (_) {},
      onError: (Object error, StackTrace stack) {
        debugPrint('Playback error: $error\n$stack');
        if (mounted) {
          setState(() {
            _failed = true;
            _errorDetail = error.toString();
          });
        }
      },
    );
    unawaited(_prepareAudio());
  }

  Future<void> _prepareAudio() async {
    try {
      final session = await AudioSession.instance;
      await session.configure(const AudioSessionConfiguration.music());
      await _player.setVolume(1.0);
    } catch (_) {
      // The player can still work on platforms without audio-session support.
    }
    await _loadSource();
  }

  void _onPlaybackState(PlayerState state) {
    if (state.processingState != ProcessingState.completed) {
      _repeatCompletionHandled = false;
    } else if (_isRangeRepeating && !_repeatCompletionHandled) {
      _repeatCompletionHandled = true;
      unawaited(_handleRangeRepeatCompletion());
    }
    _shouldCountListening =
        state.playing && state.processingState == ProcessingState.ready;
    if (_shouldCountListening) {
      if (!_listeningClock.isRunning) _listeningClock.start();
      _listeningFlushTimer ??= Timer.periodic(
        const Duration(seconds: 30),
        (_) => _recordListeningTime(),
      );
    } else {
      _recordListeningTime(resumeIfPlaying: false);
      _listeningFlushTimer?.cancel();
      _listeningFlushTimer = null;
    }
  }

  void _recordListeningTime({bool resumeIfPlaying = true}) {
    if (_listeningClock.isRunning) {
      _uncommittedListening += _listeningClock.elapsed;
      _listeningClock
        ..stop()
        ..reset();
    }
    final seconds = _uncommittedListening.inSeconds;
    _uncommittedListening -= Duration(seconds: seconds);
    if (seconds > 0) Activity.addSeconds(seconds);
    if (resumeIfPlaying && _shouldCountListening) _listeningClock.start();
  }

  Timer? _sleepTimer;
  int _sleepMinutes = 0;
  bool _isDownloading = false;
  bool _isRangeRepeating = false;
  bool _repeatCompletionHandled = false;
  int _repeatPasses = 0;
  int _repeatTarget = 0;
  List<_Ref>? _customRangeRefs;

  void _setSleepTimer(int minutes) {
    _sleepTimer?.cancel();
    setState(() => _sleepMinutes = minutes);
    if (minutes > 0) {
      _sleepTimer = Timer(Duration(minutes: minutes), () {
        _player.pause();
        if (mounted) {
          setState(() => _sleepMinutes = 0);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                SettingsScope.of(context).isEnglish
                    ? 'Sleep timer elapsed. Playback paused.'
                    : 'انتهى مؤقت النوم. تم إيقاف التلاوة مؤقتاً.',
              ),
            ),
          );
        }
      });
    }
  }

  Future<void> _handleRangeRepeatCompletion() async {
    _repeatPasses++;
    if (_repeatPasses < _repeatTarget) {
      await _player.seek(Duration.zero, index: 0);
      await _player.play();
      return;
    }
    if (mounted) setState(() => _isRangeRepeating = false);
  }

  Future<void> _showRangeRepeatDialog() async {
    if (_list.isEmpty) return;
    final current = _list[_current.clamp(0, _list.length - 1)];
    final surahId = current.verse.surah;
    final refs = _allRefs().where((ref) => ref.verse.surah == surahId).toList();
    if (refs.isEmpty) return;
    final currentAyah = current.verse.ayah;
    var startAyah = _customRangeRefs?.first.verse.ayah ?? currentAyah;
    var endAyah = _customRangeRefs?.last.verse.ayah ?? currentAyah;
    var repeatCount = 3;
    final english = SettingsScope.of(context).isEnglish;
    final selection = await showDialog<(int, int, int)>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(english ? 'Repeat ayah range' : 'تكرار نطاق آيات'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(english
                  ? 'Surah ${QuranRepository.instance.surahs[surahId - 1].name}'
                  : 'سورة ${QuranRepository.instance.surahs[surahId - 1].name}'),
              const SizedBox(height: 12),
              DropdownButtonFormField<int>(
                initialValue: startAyah,
                decoration: InputDecoration(labelText: english ? 'From ayah' : 'من الآية'),
                items: [
                  for (final ref in refs)
                    DropdownMenuItem(value: ref.verse.ayah, child: Text('${ref.verse.ayah}')),
                ],
                onChanged: (value) {
                  if (value != null) setDialogState(() {
                    startAyah = value;
                    if (endAyah < startAyah) endAyah = startAyah;
                  });
                },
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<int>(
                initialValue: endAyah,
                decoration: InputDecoration(labelText: english ? 'To ayah' : 'إلى الآية'),
                items: [
                  for (final ref in refs.where((ref) => ref.verse.ayah >= startAyah))
                    DropdownMenuItem(value: ref.verse.ayah, child: Text('${ref.verse.ayah}')),
                ],
                onChanged: (value) {
                  if (value != null) setDialogState(() => endAyah = value);
                },
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<int>(
                initialValue: repeatCount,
                decoration: InputDecoration(labelText: english ? 'Repeat count' : 'عدد مرات التكرار'),
                items: [
                  for (final count in [2, 3, 5, 10])
                    DropdownMenuItem(value: count, child: Text('$count')),
                ],
                onChanged: (value) {
                  if (value != null) setDialogState(() => repeatCount = value);
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(english ? 'Cancel' : 'إلغاء'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(
                  dialogContext, (startAyah, endAyah, repeatCount)),
              child: Text(english ? 'Start' : 'ابدأ'),
            ),
          ],
        ),
      ),
    );
    if (selection == null || !mounted) return;
    final range = refs
        .where((ref) => ref.verse.ayah >= selection.$1 && ref.verse.ayah <= selection.$2)
        .toList();
    if (range.isEmpty) return;
    await _player.setLoopMode(LoopMode.off);
    setState(() {
      _customRangeRefs = range;
      _list = range;
      _repeatTarget = selection.$3;
      _repeatPasses = 0;
      _repeatCompletionHandled = false;
      _isRangeRepeating = true;
    });
    await _loadSource();
  }

  Future<void> _startSurahDownload() async {
    final english = SettingsScope.of(context).isEnglish;
    final surahObj = QuranRepository.instance.surahs[widget.surahId - 1];
    setState(() => _isDownloading = true);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          english
              ? 'Downloading Surah ${surahObj.name}...'
              : 'جاري تنزيل تلاوة سورة ${surahObj.name}...',
        ),
      ),
    );

    final count = await AudioDownloadService.instance.downloadSurah(
      reciter: _reciter,
      surah: widget.surahId,
      totalVerses: surahObj.verses,
    );

    if (mounted) {
      setState(() => _isDownloading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            english
                ? 'Downloaded $count of ${surahObj.verses} verses.'
                : 'تم تنزيل $count من ${surahObj.verses} آية للاستماع بدون إنترنت.',
          ),
        ),
      );
      _loadSource();
    }
  }

  @override
  void dispose() {
    _sleepTimer?.cancel();
    _playbackSub?.cancel();
    _eventSub?.cancel();
    _listeningFlushTimer?.cancel();
    _recordListeningTime(resumeIfPlaying: false);
    _indexSub?.cancel();
    _player.dispose();
    super.dispose();
  }

  List<_Ref> _buildList() {
    final all = _allRefs();
    switch (_mode) {
      case RangeMode.surah:
        return all.where((r) => r.verse.surah == widget.surahId).toList();
      case RangeMode.page:
        return all.where((r) => r.page == widget.page).toList();
      case RangeMode.ayah:
        return all
            .where((r) =>
                r.verse.surah == widget.surahId &&
                r.verse.ayah == widget.startAyah)
            .toList();
    }
  }

  int _initialIndex() {
    if (_resumeAyah == null || _mode == RangeMode.ayah) return 0;
    final index = _list.indexWhere((r) => r.verse.ayah == _resumeAyah);
    return index < 0 ? 0 : index;
  }

  Future<void> _loadSource() async {
    try {
      if (mounted) setState(() {
        _failed = false;
        _errorDetail = null;
      });
      await _player.pause();
      if (_list.isEmpty) return;
      final sources = <AudioSource>[];
      for (final r in _list) {
        final pathOrUrl = await AudioDownloadService.instance
            .getAyahAudioUri(_reciter, r.verse.surah, r.verse.ayah);
        final uri = pathOrUrl.startsWith('http')
            ? Uri.parse(pathOrUrl)
            : Uri.file(pathOrUrl);
        sources.add(
          AudioSource.uri(
            uri,
            headers: pathOrUrl.startsWith('http')
                ? const {'User-Agent': 'Mozilla/5.0 (Android) QuranApp/1.0'}
                : null,
            tag: MediaItem(
              id: '${r.verse.surah}:${r.verse.ayah}',
              album: 'القرآن الكريم',
              title:
                  'سورة ${QuranRepository.instance.surahs[r.verse.surah - 1].name} - آية ${r.verse.ayah}',
              artist: _reciter.localizedName(false),
            ),
          ),
        );
      }
      await _player.setAudioSource(
        ConcatenatingAudioSource(
          useLazyPreparation: true,
          children: sources,
        ),
        initialIndex: _initialIndex(),
      );
      if (mounted) setState(() => _current = _initialIndex());
      await _player.play();
    } catch (error) {
      debugPrint('Audio source failed: $error');
      if (mounted) setState(() {
        _failed = true;
        _errorDetail = error.toString();
      });
    }
  }

  Future<void> _changeReciter(Reciter reciter) async {
    if (reciter.id == _reciter.id) return;
    final resume = _player.playing;
    final index = _current.clamp(0, _list.length - 1).toInt();
    setState(() {
      _reciter = reciter;
      _failed = false;
    });
    final settings =
        context.getInheritedWidgetOfExactType<SettingsScope>()?.notifier;
    if (settings != null) await settings.setReciter(reciter.id);
    try {
      await _player.pause();
      if (_list.isEmpty) return;
      final sources = <AudioSource>[];
      for (final r in _list) {
        final pathOrUrl = await AudioDownloadService.instance
            .getAyahAudioUri(reciter, r.verse.surah, r.verse.ayah);
        final uri = pathOrUrl.startsWith('http')
            ? Uri.parse(pathOrUrl)
            : Uri.file(pathOrUrl);
        sources.add(
          AudioSource.uri(
            uri,
            headers: pathOrUrl.startsWith('http')
                ? const {'User-Agent': 'Mozilla/5.0 (Android) QuranApp/1.0'}
                : null,
            tag: MediaItem(
              id: '${r.verse.surah}:${r.verse.ayah}',
              album: 'القرآن الكريم',
              title:
                  'سورة ${QuranRepository.instance.surahs[r.verse.surah - 1].name} - آية ${r.verse.ayah}',
              artist: reciter.localizedName(false),
            ),
          ),
        );
      }
      await _player.setAudioSource(
        ConcatenatingAudioSource(
          useLazyPreparation: true,
          children: sources,
        ),
        initialIndex: index,
      );
      _current = index;
      if (resume) await _player.play();
      if (mounted) setState(() {});
    } catch (e) {
      if (mounted) {
        setState(() {
          _failed = true;
          _errorDetail = e.toString();
        });
      }
    }
  }

  void _onIndex(int? i) {
    if (i == null || i >= _list.length) return;
    if (mounted) setState(() => _current = i);
    final ref = _list[i];
    final settings = SettingsScope.of(context);
    unawaited(settings.setAudioPosition(
        surah: ref.verse.surah, ayah: ref.verse.ayah, page: ref.page));
    unawaited(AccountService.instance.saveLocalSettings(settings));
    widget.onVerseChanged?.call(ref.verse, ref.page);
    if (_itemScroll.isAttached) {
      _itemScroll.scrollTo(
          index: i,
          duration: const Duration(milliseconds: 300),
          alignment: 0.3);
    }
  }

  void _changeMode(RangeMode mode) {
    _mode = mode;
    _customRangeRefs = null;
    _isRangeRepeating = false;
    _repeatCompletionHandled = false;
    _list = _buildList();
    _loadSource();
  }

  void _cycleSpeed() {
    setState(() => _speedIndex = (_speedIndex + 1) % _speeds.length);
    _player.setSpeed(_speeds[_speedIndex]);
  }

  @override
  Widget build(BuildContext context) {
    final english = SettingsScope.of(context).isEnglish;
    final colors = Theme.of(context).colorScheme;
    final surahName = QuranRepository.instance.surahs[widget.surahId - 1].name;

    if (widget.mushafOverlay) return _mushafPlayer(english);

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        foregroundColor: colors.onSurface,
        title: Text(
          '$surahName - ${_reciter.localizedName(english)}',
          style: const TextStyle(fontSize: 16),
        ),
        actions: [
          IconButton(
            tooltip: english ? 'Repeat an ayah range' : 'تكرار نطاق آيات',
            icon: Icon(
              Icons.repeat_rounded,
              color: _isRangeRepeating ? colors.primary : colors.onSurface,
            ),
            onPressed: _showRangeRepeatDialog,
          ),
          IconButton(
            tooltip: english ? 'Download Surah audio' : 'تنزيل تلاوة السورة',
            icon: Icon(_isDownloading ? Icons.downloading : Icons.download),
            onPressed: _isDownloading ? null : _startSurahDownload,
          ),
          PopupMenuButton<int>(
            tooltip: english ? 'Sleep timer' : 'مؤقت النوم',
            icon: Icon(
              Icons.timer_outlined,
              color: _sleepMinutes > 0 ? colors.primary : colors.onSurface,
            ),
            onSelected: _setSleepTimer,
            itemBuilder: (context) => [
              PopupMenuItem(
                value: 0,
                child: Text(english ? 'Off' : 'إيقاف المؤقت'),
              ),
              PopupMenuItem(
                value: 15,
                child: Text(english ? '15 minutes' : '15 دقيقة'),
              ),
              PopupMenuItem(
                value: 30,
                child: Text(english ? '30 minutes' : '30 دقيقة'),
              ),
              PopupMenuItem(
                value: 60,
                child: Text(english ? '60 minutes' : 'ساعة واحدة'),
              ),
            ],
          ),
          PopupMenuButton<Reciter>(
            tooltip: english ? 'Choose reciter' : 'اختيار القارئ',
            icon: const Icon(Icons.record_voice_over_rounded),
            onSelected: _changeReciter,
            itemBuilder: (context) => [
              for (final reciter in reciters)
                PopupMenuItem(
                  value: reciter,
                  child: Row(
                    children: [
                      if (reciter.id == _reciter.id)
                        Icon(Icons.check,
                            size: 18,
                            color: Theme.of(context).colorScheme.primary)
                      else
                        const SizedBox(width: 18),
                      const SizedBox(width: 8),
                      Text(reciter.localizedName(english)),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
      body: _failed
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  english
                      ? 'Could not load audio. Check the internet connection.'
                      : 'تعذّر تحميل الصوت. تأكد من الإنترنت.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: colors.onSurface),
                ),
              ),
            )
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
                  child: SegmentedButton<RangeMode>(
                    segments: [
                      ButtonSegment(
                          value: RangeMode.ayah,
                          label: Text(english ? 'Verse' : 'الآية')),
                      ButtonSegment(
                          value: RangeMode.page,
                          label: Text(english ? 'Page' : 'الصفحة')),
                      ButtonSegment(
                          value: RangeMode.surah,
                          label: Text(english ? 'Surah' : 'السورة')),
                    ],
                    selected: {_mode},
                    onSelectionChanged: (s) => _changeMode(s.first),
                  ),
                ),
                Expanded(
                  child: ScrollablePositionedList.builder(
                    itemCount: _list.length,
                    itemScrollController: _itemScroll,
                    padding: const EdgeInsets.fromLTRB(14, 8, 14, 12),
                    itemBuilder: (context, i) => _verseTile(i),
                  ),
                ),
                _bottomPlayer(english),
              ],
            ),
    );
  }

  Widget _mushafPlayer(bool english) {
    final colors = Theme.of(context).colorScheme;
    final current =
        _list.isEmpty ? null : _list[_current.clamp(0, _list.length - 1)];
    return Material(
      color: colors.surface,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(children: [
                IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close)),
                Expanded(
                  child: PopupMenuButton<Reciter>(
                    onSelected: _changeReciter,
                    itemBuilder: (context) => [
                      for (final reciter in reciters)
                        PopupMenuItem(
                            value: reciter,
                            child: Text(reciter.localizedName(english))),
                    ],
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 10),
                      decoration: BoxDecoration(
                          border: Border.all(color: colors.outlineVariant),
                          borderRadius: BorderRadius.circular(24)),
                      child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Flexible(
                                child: Text(_reciter.localizedName(english),
                                    overflow: TextOverflow.ellipsis)),
                            const SizedBox(width: 8),
                            const Icon(Icons.keyboard_arrow_down),
                          ]),
                    ),
                  ),
                ),
                IconButton(
                    onPressed: () => _player.setLoopMode(
                        _player.loopMode == LoopMode.one
                            ? LoopMode.off
                            : LoopMode.one),
                    icon: Icon(Icons.repeat_one,
                        color: _player.loopMode == LoopMode.one
                            ? colors.primary
                            : colors.onSurfaceVariant)),
              ]),
              if (current != null)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Text(
                      '${QuranRepository.instance.surahs[current.verse.surah - 1].name} · ${english ? 'Ayah' : 'آية'} ${current.verse.ayah}',
                      style: TextStyle(color: colors.onSurfaceVariant)),
                ),
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                IconButton(
                    onPressed:
                        _player.hasPrevious ? _player.seekToPrevious : null,
                    icon: const Icon(Icons.skip_previous_rounded),
                    iconSize: 30),
                const SizedBox(width: 14),
                StreamBuilder<PlayerState>(
                  stream: _player.playerStateStream,
                  builder: (context, snapshot) {
                    final playing = snapshot.data?.playing ?? false;
                    return IconButton.filled(
                      style: IconButton.styleFrom(
                          backgroundColor: colors.primary,
                          foregroundColor: colors.onPrimary,
                          minimumSize: const Size(58, 58)),
                      onPressed: playing ? _player.pause : _player.play,
                      icon: Icon(
                          playing
                              ? Icons.pause_rounded
                              : Icons.play_arrow_rounded,
                          size: 30),
                    );
                  },
                ),
                const SizedBox(width: 14),
                IconButton(
                    onPressed: _player.hasNext ? _player.seekToNext : null,
                    icon: const Icon(Icons.skip_next_rounded),
                    iconSize: 30),
                const SizedBox(width: 8),
                OutlinedButton(
                    onPressed: _cycleSpeed,
                    child: Text('${_speeds[_speedIndex]}×')),
              ]),
              if (_failed)
                Column(
                  children: [
                    Text(
                        english
                            ? 'Could not load audio. Check your connection.'
                            : 'تعذّر تحميل التلاوة. تأكد من الاتصال بالإنترنت.',
                        style: TextStyle(color: colors.error)),
                    if (_errorDetail != null)
                      SelectableText(
                        _errorDetail!,
                        textAlign: TextAlign.center,
                        maxLines: 3,
                        style: TextStyle(
                            fontSize: 10, color: colors.onSurfaceVariant),
                      ),
                    TextButton.icon(
                      onPressed: _loadSource,
                      icon: const Icon(Icons.refresh),
                      label: Text(context.tr('retry')),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _verseTile(int i) {
    final colors = Theme.of(context).colorScheme;
    final r = _list[i];
    final active = i == _current;
    final ink = active ? colors.onPrimaryContainer : colors.onSurface;
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () {
        _player.seek(Duration.zero, index: i);
        _player.play();
      },
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color:
              active ? colors.primaryContainer : colors.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              r.verse.text,
              textDirection: TextDirection.rtl,
              textAlign: TextAlign.right,
              style: TextStyle(
                  fontFamily: SettingsScope.of(context).quranFontFamily,
                  fontSize: 24,
                  height: 1.8,
                  color: ink),
            ),
            const SizedBox(height: 4),
            Text(
              '${QuranRepository.instance.surahs[r.verse.surah - 1].name} : ${r.verse.ayah}',
              style: TextStyle(
                  fontSize: 12,
                  color: active
                      ? colors.onPrimaryContainer
                      : colors.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }

  Widget _bottomPlayer(bool english) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border(top: BorderSide(color: colors.outlineVariant)),
      ),
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 10),
      child: SafeArea(
        top: false,
        child: StreamBuilder<PlayerState>(
          stream: _player.playerStateStream,
          builder: (context, stateSnap) {
            final playing = stateSnap.data?.playing ?? false;
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                StreamBuilder<Duration>(
                  stream: _player.positionStream,
                  builder: (context, posSnap) => StreamBuilder<Duration?>(
                    stream: _player.durationStream,
                    builder: (context, durSnap) {
                      final total = durSnap.data ?? Duration.zero;
                      final pos = posSnap.data ?? Duration.zero;
                      final max = total.inMilliseconds.toDouble();
                      final value = pos.inMilliseconds
                          .clamp(0, total.inMilliseconds)
                          .toDouble();
                      return Column(
                        children: [
                          Slider(
                            activeColor: colors.primary,
                            inactiveColor:
                                colors.onSurfaceVariant.withValues(alpha: .45),
                            value: max == 0 ? 0 : value,
                            max: max == 0 ? 1 : max,
                            onChanged: max == 0
                                ? null
                                : (v) => _player
                                    .seek(Duration(milliseconds: v.round())),
                          ),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(_fmt(pos),
                                  style: TextStyle(
                                      color: colors.onSurfaceVariant,
                                      fontSize: 12)),
                              Text(_fmt(total),
                                  style: TextStyle(
                                      color: colors.onSurfaceVariant,
                                      fontSize: 12)),
                            ],
                          ),
                        ],
                      );
                    },
                  ),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    IconButton(
                      color: colors.onSurface,
                      icon: const Icon(Icons.skip_previous),
                      onPressed: () => _player.seekToPrevious(),
                    ),
                    IconButton.filled(
                      style: IconButton.styleFrom(
                          backgroundColor: colors.primary,
                          foregroundColor: colors.onPrimary),
                      icon: Icon(playing ? Icons.pause : Icons.play_arrow),
                      onPressed: () =>
                          playing ? _player.pause() : _player.play(),
                    ),
                    IconButton(
                      color: colors.onSurface,
                      icon: const Icon(Icons.skip_next),
                      onPressed: () => _player.seekToNext(),
                    ),
                    StreamBuilder<LoopMode>(
                      stream: _player.loopModeStream,
                      builder: (context, snap) {
                        final one = snap.data == LoopMode.one;
                        return IconButton(
                          tooltip: english ? 'Repeat verse' : 'تكرار الآية',
                          color: one ? colors.primary : colors.onSurface,
                          icon: const Icon(Icons.repeat_one),
                          onPressed: () => _player
                              .setLoopMode(one ? LoopMode.off : LoopMode.one),
                        );
                      },
                    ),
                    OutlinedButton(
                      style: OutlinedButton.styleFrom(
                          foregroundColor: colors.primary,
                          side: BorderSide(color: colors.primary)),
                      onPressed: _cycleSpeed,
                      child: Text('${_speeds[_speedIndex]}x'),
                    ),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
