import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../l10n.dart';
import 'azkar_category_screen.dart';

class AzkarItem {
  const AzkarItem({required this.text, required this.count});

  final String text;
  final int count;

  factory AzkarItem.fromJson(Map<String, dynamic> j) =>
      AzkarItem(text: j['text'] as String, count: j['count'] as int);
}

class AzkarCategory {
  const AzkarCategory({
    required this.id,
    required this.title,
    required this.source,
    required this.items,
    this.description = '',
    this.icon = 'auto_awesome',
  });

  final String id;
  final String title;
  final String source;
  final List<AzkarItem> items;
  final String description;
  final String icon;

  factory AzkarCategory.fromJson(Map<String, dynamic> j) => AzkarCategory(
        id: j['id'] as String,
        title: j['title'] as String,
        source: (j['source'] as String?) ?? '',
        description: (j['description'] as String?) ?? '',
        icon: (j['icon'] as String?) ?? 'auto_awesome',
        items: (j['items'] as List)
            .map((e) => AzkarItem.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

Future<List<AzkarCategory>> loadAzkar() async {
  final raw =
      jsonDecode(await rootBundle.loadString('assets/data/azkar.json')) as List;
  return raw
      .map((e) => AzkarCategory.fromJson(e as Map<String, dynamic>))
      .toList();
}

class AzkarScreen extends StatefulWidget {
  const AzkarScreen({super.key});

  @override
  State<AzkarScreen> createState() => _AzkarScreenState();
}

class _AzkarScreenState extends State<AzkarScreen> {
  late final Future<List<AzkarCategory>> _future = loadAzkar();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('home_azkar'))),
      body: FutureBuilder<List<AzkarCategory>>(
        future: _future,
        builder: (context, snap) {
          if (snap.hasError) return Center(child: Text('${snap.error}'));
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final categories = snap.data!;
          return ListView.separated(
            padding: const EdgeInsets.symmetric(vertical: 8),
            itemCount: categories.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final c = categories[index];
              final detail = c.description.isEmpty
                  ? '${c.items.length} ${context.tr('adhkar_count')}'
                  : c.description;
              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 16),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                        builder: (_) => AzkarCategoryScreen(category: c)),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 18),
                    child: Row(
                      children: [
                        _CategoryIcon(
                            icon: _categoryIcons[c.icon] ??
                                Icons.auto_awesome_rounded),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(c.title,
                                  style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 17,
                                      color: colors.onSurface)),
                              const SizedBox(height: 4),
                              Text(detail,
                                  style: TextStyle(
                                      fontSize: 13,
                                      color: colors.onSurfaceVariant),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Icon(Icons.chevron_left_rounded,
                            color: colors.onSurfaceVariant, size: 26),
                      ],
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

const _categoryIcons = <String, IconData>{
  'sun': Icons.wb_sunny_rounded,
  'moon': Icons.dark_mode_rounded,
  'sleep': Icons.bedtime_rounded,
  'wake': Icons.alarm_rounded,
  'prayer': Icons.self_improvement_rounded,
  'home_out': Icons.logout_rounded,
  'home_in': Icons.home_rounded,
  'mosque': Icons.mosque,
  'adhan': Icons.notifications_active_rounded,
  'water': Icons.water_drop_rounded,
};

class _CategoryIcon extends StatelessWidget {
  const _CategoryIcon({required this.icon});

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      width: 56,
      height: 56,
      decoration: BoxDecoration(
        color: colors.primary.withValues(alpha: .11),
        shape: BoxShape.circle,
        border: Border.all(color: colors.primary.withValues(alpha: .16)),
      ),
      child: Icon(icon, color: colors.primary, size: 27),
    );
  }
}
