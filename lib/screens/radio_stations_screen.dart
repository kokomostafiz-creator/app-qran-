import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/unified_audio_service.dart';

/// Live Radio Stations directory (`كل الإذاعات والمحطات`) with category tabs
/// (الكل، الإذاعات الأصلية، المفضلة، تفسير ورقية) and persistent favorites.
class RadioStationsScreen extends StatefulWidget {
  final int initialTab;

  const RadioStationsScreen({super.key, this.initialTab = 0});

  @override
  State<RadioStationsScreen> createState() => _RadioStationsScreenState();
}

class _RadioStationsScreenState extends State<RadioStationsScreen>
    with SingleTickerProviderStateMixin {
  static const _kFavStationsKey = 'favorite_radio_stations_v1';

  static const List<RadioStationItem> _stations = [
    RadioStationItem(
      id: 'cairo_quran',
      name: 'إذاعة القرآن الكريم — القاهرة',
      category: 'original',
      streamUrl: 'https://stream.radiojar.com/8s5u5tpdtwzuv',
      subtitle: 'تلاوات نادرة وبرامج دينية • ٢٤ ساعة',
    ),
    RadioStationItem(
      id: 'makkah_quran',
      name: 'إذاعة القرآن الكريم — مكة المكرمة',
      category: 'original',
      streamUrl: 'https://backup.qurango.net/radio/tarateel',
      subtitle: 'تلاوات الحرم المكي المبارك',
    ),
    RadioStationItem(
      id: 'riyadh_quran',
      name: 'إذاعة القرآن الكريم — الرياض',
      category: 'original',
      streamUrl: 'https://n0a.radiojar.com/4wqre23fytzuv',
      subtitle: 'تلاوات متواصلة وبرامج علمية',
    ),
    RadioStationItem(
      id: 'tafsir_shaarawi',
      name: 'إذاعة تفسير الشعراوي',
      category: 'tafsir',
      streamUrl: 'https://backup.qurango.net/radio/tafseer',
      subtitle: 'تفسير وخواطر إيمانية',
    ),
    RadioStationItem(
      id: 'tafsir_mukhtasar',
      name: 'إذاعة المختصر في التفسير',
      category: 'tafsir',
      streamUrl: 'https://backup.qurango.net/radio/mukhtasar_altafsir',
      subtitle: 'تفسير ميسر للقرآن الكريم',
    ),
    RadioStationItem(
      id: 'ruqya_shariya',
      name: 'إذاعة الرقية الشرعية',
      category: 'ruqya',
      streamUrl: 'https://backup.qurango.net/radio/roqiah',
      subtitle: 'آيات السكينة والشفاء والتحصين',
    ),
    RadioStationItem(
      id: 'sakinah_azkar',
      name: 'إذاعة آيات السكينة والأذكار',
      category: 'ruqya',
      streamUrl: 'https://backup.qurango.net/radio/sakeenah',
      subtitle: 'تلاوات هادئة للطمأنينة',
    ),
  ];

  late final TabController _tabController = TabController(
    length: 4,
    vsync: this,
    initialIndex: widget.initialTab.clamp(0, 3),
  );
  Set<String> _favorites = {};
  String _query = '';

  @override
  void initState() {
    super.initState();
    _loadFavorites();
  }

  Future<void> _loadFavorites() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getStringList(_kFavStationsKey) ?? const [];
    if (mounted) setState(() => _favorites = saved.toSet());
  }

  Future<void> _toggleFavorite(String id) async {
    final next = Set<String>.from(_favorites);
    if (next.contains(id)) {
      next.remove(id);
    } else {
      next.add(id);
    }
    setState(() => _favorites = next);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_kFavStationsKey, next.toList());
  }

  List<RadioStationItem> _itemsForTab(int tabIndex) {
    return _stations.where((s) {
      if (_query.isNotEmpty &&
          !s.name.contains(_query) &&
          !s.subtitle.contains(_query)) {
        return false;
      }
      switch (tabIndex) {
        case 1:
          return s.category == 'original';
        case 2:
          return _favorites.contains(s.id);
        case 3:
          return s.category == 'tafsir' || s.category == 'ruqya';
        default:
          return true;
      }
    }).toList();
  }

  Future<void> _playStation(RadioStationItem station) async {
    await UnifiedAudioController.instance.playLiveRadio(station);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('جاري تشغيل: ${station.name}')),
      );
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final accent = cs.primary;

    return Scaffold(
      appBar: AppBar(
        title: const Text('كل الإذاعات والمحطات'),
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          indicatorColor: accent,
          labelColor: accent,
          tabs: const [
            Tab(text: 'الكل'),
            Tab(text: 'الإذاعات الأصلية'),
            Tab(text: 'المفضلة'),
            Tab(text: 'تفسير ورقية'),
          ],
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
            child: TextField(
              onChanged: (v) => setState(() => _query = v.trim()),
              decoration: InputDecoration(
                hintText: 'ابحث عن محطة إذاعية...',
                prefixIcon: const Icon(Icons.search_rounded),
                filled: true,
                fillColor: cs.surface,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide(color: accent.withValues(alpha: 0.25)),
                ),
              ),
            ),
          ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: List.generate(4, (tabIndex) {
                final items = _itemsForTab(tabIndex);
                if (items.isEmpty) {
                  return Center(
                    child: Text(
                      tabIndex == 2
                          ? 'لا توجد محطات في المفضلة بعد'
                          : 'لا توجد نتائج مطابقة',
                      style: TextStyle(color: cs.onSurfaceVariant),
                    ),
                  );
                }
                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
                  itemCount: items.length,
                  itemBuilder: (context, index) {
                    final station = items[index];
                    final isFav = _favorites.contains(station.id);
                    return Card(
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: accent.withValues(alpha: 0.16),
                          child: Icon(Icons.radio_rounded, color: accent),
                        ),
                        title: Text(
                          station.name,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Text(station.subtitle),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              onPressed: () => _toggleFavorite(station.id),
                              icon: Icon(
                                isFav
                                    ? Icons.favorite_rounded
                                    : Icons.favorite_border_rounded,
                                color: isFav ? accent : cs.onSurfaceVariant,
                              ),
                            ),
                            IconButton.filled(
                              onPressed: () => _playStation(station),
                              icon: const Icon(Icons.play_arrow_rounded),
                            ),
                          ],
                        ),
                        onTap: () => _playStation(station),
                      ),
                    );
                  },
                );
              }),
            ),
          ),
        ],
      ),
    );
  }
}
