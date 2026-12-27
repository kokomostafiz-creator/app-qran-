import 'package:flutter/material.dart';

import '../app_settings.dart';
import '../data/reciters.dart';
import '../services/unified_audio_service.dart';
import '../theme/app_theme.dart';
import 'radio_reciters_screen.dart';
import 'radio_stations_screen.dart';

/// Unified Quran Radio & Audio Player screen (`إذاعة القرآن والمشغل`)
/// inspired by Bosalty: vinyl disc artwork, Live Radio vs Reciter Surah mode
/// switcher, sleep timer, accent quick switcher, and 2x2 category grid.
class RadioScreen extends StatefulWidget {
  const RadioScreen({super.key});

  @override
  State<RadioScreen> createState() => _RadioScreenState();
}

class _RadioScreenState extends State<RadioScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _discController = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 12),
  );

  double _volume = 0.85;
  bool _isFavorite = false;
  PlaybackMode _selectedTabMode = PlaybackMode.liveRadio;

  @override
  void initState() {
    super.initState();
    UnifiedAudioController.instance.addListener(_syncAnimation);
    _syncAnimation();
  }

  void _syncAnimation() {
    final audio = UnifiedAudioController.instance;
    if (audio.isPlaying) {
      if (!_discController.isAnimating) _discController.repeat();
    } else {
      if (_discController.isAnimating) _discController.stop();
    }
  }

  @override
  void dispose() {
    UnifiedAudioController.instance.removeListener(_syncAnimation);
    _discController.dispose();
    super.dispose();
  }

  Future<void> _switchMode(PlaybackMode mode) async {
    setState(() => _selectedTabMode = mode);
    final audio = UnifiedAudioController.instance;
    if (mode == PlaybackMode.liveRadio) {
      await audio.playLiveRadio(
        const RadioStationItem(
          id: 'cairo_quran',
          name: 'إذاعة القرآن الكريم — القاهرة',
          category: 'original',
          streamUrl: 'https://stream.radiojar.com/8s5u5tpdtwzuv',
          subtitle: 'بث مباشر • ٢٤ ساعة',
        ),
      );
    } else {
      final settings = SettingsScope.of(context);
      final reciter = reciterById(settings.reciterId);
      await audio.playReciterSurah(
        reciterId: reciter.id,
        reciterName: reciter.nameAr,
        surahNumber: 1,
        surahName: 'الفاتحة',
        remoteUrl: reciter.ayahUrl(1, 1),
      );
    }
  }

  void _showSleepTimerSheet() {
    final audio = UnifiedAudioController.instance;
    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'مؤقت إيقاف التلاوة',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ),
            for (final mins in [15, 30, 45, 60])
              ListTile(
                leading: const Icon(Icons.bedtime_outlined),
                title: Text('إيقاف بعد $mins دقيقة'),
                onTap: () {
                  audio.startSleepTimer(Duration(minutes: mins));
                  Navigator.pop(ctx);
                },
              ),
            if (audio.sleepRemaining != null)
              ListTile(
                leading: const Icon(Icons.cancel_outlined),
                title: const Text('إلغاء المؤقت الحالي'),
                onTap: () {
                  audio.cancelSleepTimer();
                  Navigator.pop(ctx);
                },
              ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }

  String _formatSleep(Duration d) {
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final accent = cs.primary;
    final settings = SettingsScope.of(context);
    final audio = UnifiedAudioController.instance;

    return Scaffold(
      appBar: AppBar(
        title: const Text('إذاعة القرآن والمشغل'),
        actions: [
          IconButton(
            tooltip: 'مؤقت النوم',
            onPressed: _showSleepTimerSheet,
            icon: Icon(
              audio.sleepRemaining != null
                  ? Icons.bedtime_rounded
                  : Icons.bedtime_outlined,
              color: audio.sleepRemaining != null ? accent : null,
            ),
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: audio,
        builder: (context, _) {
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
            children: [
              // Mode Switcher
              SegmentedButton<PlaybackMode>(
                segments: const [
                  ButtonSegment(
                    value: PlaybackMode.liveRadio,
                    icon: Icon(Icons.radio_rounded),
                    label: Text('بث إذاعي مباشر'),
                  ),
                  ButtonSegment(
                    value: PlaybackMode.surahPlaylist,
                    icon: Icon(Icons.library_music_rounded),
                    label: Text('تلاوة القارئ بالسورة'),
                  ),
                ],
                selected: {_selectedTabMode},
                onSelectionChanged: (set) => _switchMode(set.first),
              ),
              const SizedBox(height: 18),

              // Vinyl Player Card
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: cs.surface,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: accent.withValues(alpha: 0.28)),
                ),
                child: Column(
                  children: [
                    RotationTransition(
                      turns: _discController,
                      child: Container(
                        width: 156,
                        height: 156,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: RadialGradient(
                            colors: [
                              accent.withValues(alpha: 0.22),
                              const Color(0xFF141418),
                              const Color(0xFF0A0A0D),
                            ],
                          ),
                          border: Border.all(
                            color: accent.withValues(alpha: 0.65),
                            width: 3,
                          ),
                        ),
                        child: Center(
                          child: Container(
                            width: 52,
                            height: 52,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: accent,
                            ),
                            child: Icon(
                              audio.mode == PlaybackMode.liveRadio
                                  ? Icons.radio_rounded
                                  : Icons.mosque_rounded,
                              color: cs.onPrimary,
                              size: 26,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      audio.title,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontFamily: 'Amiri',
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      audio.sleepRemaining != null
                          ? '${audio.subtitle} • الإيقاف بعد ${_formatSleep(audio.sleepRemaining!)}'
                          : audio.subtitle,
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        IconButton(
                          onPressed: () =>
                              setState(() => _isFavorite = !_isFavorite),
                          icon: Icon(
                            _isFavorite
                                ? Icons.favorite_rounded
                                : Icons.favorite_border_rounded,
                            color: _isFavorite ? accent : cs.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(width: 10),
                        IconButton.filledTonal(
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute(
                                builder: (_) => const RadioStationsScreen()),
                          ),
                          icon: const Icon(Icons.skip_previous_rounded),
                        ),
                        const SizedBox(width: 12),
                        SizedBox(
                          width: 60,
                          height: 60,
                          child: IconButton.filled(
                            onPressed: audio.togglePlayPause,
                            icon: audio.isBuffering
                                ? SizedBox(
                                    width: 24,
                                    height: 24,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.5,
                                      color: cs.onPrimary,
                                    ),
                                  )
                                : Icon(
                                    audio.isPlaying
                                        ? Icons.pause_rounded
                                        : Icons.play_arrow_rounded,
                                    size: 32,
                                  ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        IconButton.filledTonal(
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute(
                                builder: (_) => const RadioRecitersScreen()),
                          ),
                          icon: const Icon(Icons.skip_next_rounded),
                        ),
                        const SizedBox(width: 10),
                        IconButton(
                          onPressed: _showSleepTimerSheet,
                          icon: const Icon(Icons.timer_outlined),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Icon(Icons.volume_down_rounded,
                            size: 18, color: cs.onSurfaceVariant),
                        Expanded(
                          child: Slider(
                            value: _volume,
                            onChanged: (v) {
                              setState(() => _volume = v);
                              audio.setVolume(v);
                            },
                          ),
                        ),
                        Icon(Icons.volume_up_rounded,
                            size: 18, color: cs.onSurfaceVariant),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Quick Accent Color Switcher
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: cs.surface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: accent.withValues(alpha: 0.22)),
                ),
                child: Row(
                  children: [
                    Text(
                      'لون المشغل والتطبيق',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: cs.onSurface,
                      ),
                    ),
                    const Spacer(),
                    ...List.generate(AppColors.accentPresets.length, (i) {
                      final c = AppColors.accentPresets[i];
                      final selected = settings.accentColorIndex == i;
                      return GestureDetector(
                        onTap: () => settings.setAccentColorIndex(i),
                        child: Container(
                          margin: const EdgeInsets.only(right: 6),
                          width: 24,
                          height: 24,
                          decoration: BoxDecoration(
                            color: c,
                            shape: BoxShape.circle,
                            border: selected
                                ? Border.all(color: cs.onSurface, width: 2.5)
                                : null,
                          ),
                        ),
                      );
                    }),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // 2x2 Category Cards
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                childAspectRatio: 1.5,
                children: [
                  _CategoryCard(
                    icon: Icons.record_voice_over_rounded,
                    title: 'إذاعات المقرئين',
                    subtitle: 'مرتل • مجود • ورش',
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                          builder: (_) => const RadioRecitersScreen()),
                    ),
                  ),
                  _CategoryCard(
                    icon: Icons.radio_rounded,
                    title: 'كل الإذاعات',
                    subtitle: 'محطات مباشرة ٢٤ ساعة',
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                          builder: (_) =>
                              const RadioStationsScreen(initialTab: 0)),
                    ),
                  ),
                  _CategoryCard(
                    icon: Icons.mosque_rounded,
                    title: 'الإذاعات الأصلية',
                    subtitle: 'القاهرة • مكة • الرياض',
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                          builder: (_) =>
                              const RadioStationsScreen(initialTab: 1)),
                    ),
                  ),
                  _CategoryCard(
                    icon: Icons.menu_book_rounded,
                    title: 'تفسير ورقية',
                    subtitle: 'تفسير ميسر وآيات السكينة',
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                          builder: (_) =>
                              const RadioStationsScreen(initialTab: 3)),
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

class _CategoryCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _CategoryCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final accent = cs.primary;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: cs.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: accent.withValues(alpha: 0.25)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: accent, size: 24),
            const SizedBox(height: 8),
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
            ),
            Text(
              subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 11, color: cs.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}
