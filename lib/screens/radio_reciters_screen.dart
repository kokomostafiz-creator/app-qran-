import 'package:flutter/material.dart';

import '../data/reciters.dart';
import '../services/unified_audio_service.dart';

class _ReciterRadioEntry {
  final String id;
  final String name;
  final String riwayah;
  final String style; // مرتل, مجود
  final String streamUrl;

  const _ReciterRadioEntry({
    required this.id,
    required this.name,
    required this.riwayah,
    required this.style,
    required this.streamUrl,
  });
}

/// Reciter Radios & On-Demand Surah Playback screen (`إذاعات المقرئين`).
class RadioRecitersScreen extends StatefulWidget {
  const RadioRecitersScreen({super.key});

  @override
  State<RadioRecitersScreen> createState() => _RadioRecitersScreenState();
}

class _RadioRecitersScreenState extends State<RadioRecitersScreen> {
  static const List<_ReciterRadioEntry> _catalog = [
    _ReciterRadioEntry(
      id: 'radio_alafasy',
      name: 'مشاري راشد العفاسي',
      riwayah: 'حفص عن عاصم',
      style: 'مرتل',
      streamUrl: 'https://backup.qurango.net/radio/mishary_alafasi',
    ),
    _ReciterRadioEntry(
      id: 'radio_minshawi',
      name: 'محمد صديق المنشاوي',
      riwayah: 'حفص عن عاصم',
      style: 'مجود',
      streamUrl: 'https://backup.qurango.net/radio/mohammed_siddiq_alminshawi_mojawwad',
    ),
    _ReciterRadioEntry(
      id: 'radio_abdulbasit',
      name: 'عبد الباسط عبد الصمد',
      riwayah: 'حفص عن عاصم',
      style: 'مجود',
      streamUrl: 'https://backup.qurango.net/radio/abdulbasit_abdulsamad_mojawwad',
    ),
    _ReciterRadioEntry(
      id: 'radio_husary',
      name: 'محمود خليل الحصري',
      riwayah: 'حفص عن عاصم',
      style: 'مرتل',
      streamUrl: 'https://backup.qurango.net/radio/mahmoud_khalil_alhussary',
    ),
    _ReciterRadioEntry(
      id: 'radio_husary_warsh',
      name: 'محمود خليل الحصري (ورش)',
      riwayah: 'ورش عن نافع',
      style: 'مرتل',
      streamUrl: 'https://backup.qurango.net/radio/mahmoud_khalil_alhussary_warsh',
    ),
    _ReciterRadioEntry(
      id: 'radio_sudais',
      name: 'عبد الرحمن السديس',
      riwayah: 'حفص عن عاصم',
      style: 'مرتل',
      streamUrl: 'https://backup.qurango.net/radio/abdulrahman_alsudaes',
    ),
    _ReciterRadioEntry(
      id: 'radio_maher',
      name: 'ماهر المعيقلي',
      riwayah: 'حفص عن عاصم',
      style: 'مرتل',
      streamUrl: 'https://backup.qurango.net/radio/maher',
    ),
    _ReciterRadioEntry(
      id: 'radio_dosari',
      name: 'ياسر الدوسري',
      riwayah: 'حفص عن عاصم',
      style: 'مرتل',
      streamUrl: 'https://backup.qurango.net/radio/yasser_aldosari',
    ),
    _ReciterRadioEntry(
      id: 'radio_qatami',
      name: 'ناصر القطامي',
      riwayah: 'حفص عن عاصم',
      style: 'مرتل',
      streamUrl: 'https://backup.qurango.net/radio/nasser_alqatami',
    ),
    _ReciterRadioEntry(
      id: 'radio_ajamy',
      name: 'أحمد بن علي العجمي',
      riwayah: 'حفص عن عاصم',
      style: 'مرتل',
      streamUrl: 'https://backup.qurango.net/radio/ahmad_alajmy',
    ),
    _ReciterRadioEntry(
      id: 'radio_fares',
      name: 'فارس عباد',
      riwayah: 'حفص عن عاصم',
      style: 'مرتل',
      streamUrl: 'https://backup.qurango.net/radio/fares_abbad',
    ),
    _ReciterRadioEntry(
      id: 'radio_hudhaify',
      name: 'علي بن عبد الرحمن الحذيفي',
      riwayah: 'حفص عن عاصم',
      style: 'مرتل',
      streamUrl: 'https://backup.qurango.net/radio/ali_alhuthaifi',
    ),
  ];

  String _query = '';
  String _filter = 'الكل';

  List<_ReciterRadioEntry> get _filtered {
    return _catalog.where((item) {
      final matchesQuery = _query.isEmpty ||
          item.name.contains(_query) ||
          item.riwayah.contains(_query);
      if (!matchesQuery) return false;
      if (_filter == 'الكل') return true;
      if (_filter == 'ورش') return item.riwayah.contains('ورش');
      return item.style == _filter;
    }).toList();
  }

  Future<void> _playReciter(_ReciterRadioEntry entry) async {
    final audio = UnifiedAudioController.instance;
    try {
      await audio.playLiveRadio(
        RadioStationItem(
          id: entry.id,
          name: 'إذاعة ${entry.name}',
          category: 'reciter_radio',
          streamUrl: entry.streamUrl,
          subtitle: '${entry.riwayah} • ${entry.style}',
        ),
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('جاري تشغيل إذاعة ${entry.name}')),
        );
      }
    } catch (_) {
      // Fallback to first local reciter ayah stream if radio host is unreachable
      final local = reciters.first;
      await audio.playReciterSurah(
        reciterId: local.id,
        reciterName: entry.name,
        surahNumber: 1,
        surahName: 'الفاتحة',
        remoteUrl: local.ayahUrl(1, 1),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final accent = cs.primary;
    final items = _filtered;

    return Scaffold(
      appBar: AppBar(title: const Text('إذاعات المقرئين')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: TextField(
              onChanged: (v) => setState(() => _query = v.trim()),
              decoration: InputDecoration(
                hintText: 'ابحث عن قارئ أو رواية...',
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
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: ['الكل', 'مرتل', 'مجود', 'ورش'].map((chip) {
                final selected = _filter == chip;
                return Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: ChoiceChip(
                    label: Text(chip),
                    selected: selected,
                    onSelected: (_) => setState(() => _filter = chip),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
              itemCount: items.length,
              itemBuilder: (context, index) {
                final entry = items[index];
                return Card(
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: accent.withValues(alpha: 0.16),
                      child: Icon(Icons.record_voice_over_rounded, color: accent),
                    ),
                    title: Text(
                      entry.name,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text('${entry.riwayah} • ${entry.style}'),
                    trailing: IconButton.filled(
                      onPressed: () => _playReciter(entry),
                      icon: const Icon(Icons.play_arrow_rounded),
                      tooltip: 'تشغيل الإذاعة',
                    ),
                    onTap: () => _playReciter(entry),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
