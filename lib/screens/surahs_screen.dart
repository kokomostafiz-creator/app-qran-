import 'package:flutter/material.dart';

import '../data/quran_repository.dart';
import '../l10n.dart';
import 'audio_screen.dart';
import 'mushaf_screen.dart';

/// Surah index: search by name or number, Meccan/Medinan filter.
/// Tap a surah to read it; tap the headphones to listen.
class SurahsScreen extends StatefulWidget {
  const SurahsScreen({super.key});

  @override
  State<SurahsScreen> createState() => _SurahsScreenState();
}

class _SurahsScreenState extends State<SurahsScreen> {
  String _filter = 'all';
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final gold = Theme.of(context).colorScheme.primary;
    final q = _query.trim().toLowerCase();
    final surahs = QuranRepository.instance.surahs.where((s) {
      final typeOk = _filter == 'all' || s.type == _filter;
      final queryOk = q.isEmpty ||
          s.name.contains(q) ||
          s.transliteration.toLowerCase().contains(q) ||
          '${s.id}' == q;
      return typeOk && queryOk;
    }).toList();

    return Scaffold(
      appBar: AppBar(title: Text(context.tr('index'))),
       body: ListView.builder(
         padding: const EdgeInsets.only(bottom: 16),
         itemCount: surahs.length + 3,
         itemBuilder: (context, index) {
           if (index == 0) {
             return Padding(
               padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
               child: TextField(
                 decoration: InputDecoration(
                   hintText: context.tr('search_surah'),
                   prefixIcon: Icon(Icons.search, color: gold),
                   border: OutlineInputBorder(
                       borderRadius: BorderRadius.circular(16)),
                 ),
                 onChanged: (v) => setState(() => _query = v),
               ),
             );
           }
           if (index == 1) {
             return Padding(
               padding: const EdgeInsets.symmetric(horizontal: 12),
               child: SegmentedButton<String>(
                 segments: [
                   ButtonSegment(value: 'all', label: Text(context.tr('all'))),
                   ButtonSegment(
                       value: 'medinan', label: Text(context.tr('medinan'))),
                   ButtonSegment(
                       value: 'meccan', label: Text(context.tr('meccan'))),
                 ],
                 selected: {_filter},
                 onSelectionChanged: (s) => setState(() => _filter = s.first),
               ),
             );
           }
           if (index == 2) return const SizedBox(height: 8);

           final s = surahs[index - 3];
           return Card(
             margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
             child: ListTile(
               leading: CircleAvatar(
                 backgroundColor: gold.withValues(alpha: 0.15),
                 child: Text('${s.id}',
                     style: TextStyle(
                         color: gold, fontWeight: FontWeight.bold)),
               ),
               title: Text('${context.tr('surah')} ${s.name}',
                   style: const TextStyle(fontWeight: FontWeight.bold)),
               subtitle: Text(
                   '${s.verses} ${context.tr('verses_word')} - ${s.type == 'meccan' ? context.tr('meccan') : context.tr('medinan')}'),
               trailing: IconButton(
                 icon: Icon(Icons.headphones, color: gold),
                 onPressed: () => Navigator.of(context).push(
                   MaterialPageRoute(
                     builder: (_) => AudioScreen(
                       surahId: s.id,
                       page: s.page,
                       startAyah: 1,
                       initialMode: RangeMode.surah,
                     ),
                   ),
                 ),
               ),
               onTap: () => Navigator.of(context).push(
                 MaterialPageRoute(
                     builder: (_) => MushafScreen(initialPage: s.page)),
               ),
             ),
           );
         },
       ),
    );
  }
}
