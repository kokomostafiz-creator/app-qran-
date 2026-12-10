import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app_settings.dart';
import '../data/asma_ul_husna.dart';

class AsmaUlHusnaScreen extends StatefulWidget {
  const AsmaUlHusnaScreen({super.key});

  @override
  State<AsmaUlHusnaScreen> createState() => _AsmaUlHusnaScreenState();
}

class _AsmaUlHusnaScreenState extends State<AsmaUlHusnaScreen> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final english = SettingsScope.of(context).isEnglish;
    final colors = Theme.of(context).colorScheme;
    final filtered = <(int, AllahName)>[
      for (var i = 0; i < allahNames.length; i++)
        if (_query.isEmpty ||
            allahNames[i].name.contains(_query.trim()) ||
            allahNames[i].meaning.contains(_query.trim()))
          (i + 1, allahNames[i]),
    ];
    return Scaffold(
      appBar:
          AppBar(title: Text(english ? 'The 99 Names' : 'أسماء الله الحسنى')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
            child: TextField(
              textDirection: TextDirection.rtl,
              decoration: InputDecoration(
                hintText: english ? 'Search names' : 'ابحث عن اسم',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _query.isEmpty
                    ? null
                    : IconButton(
                        onPressed: () => setState(() => _query = ''),
                        icon: const Icon(Icons.close),
                      ),
              ),
              onChanged: (value) => setState(() => _query = value),
            ),
          ),
          Expanded(
            child: GridView.builder(
              padding: const EdgeInsets.fromLTRB(14, 8, 14, 24),
              itemCount: filtered.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: .88,
              ),
              itemBuilder: (context, index) {
                final (number, item) = filtered[index];
                return Card(
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () => _showDetails(context, number, item, english),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text('$number',
                              style: TextStyle(
                                  color: colors.onSurfaceVariant,
                                  fontSize: 12)),
                          const SizedBox(height: 8),
                          Text(item.name,
                              textAlign: TextAlign.center,
                              textDirection: TextDirection.rtl,
                              style: TextStyle(
                                  fontFamily: 'Amiri',
                                  fontSize: 25,
                                  fontWeight: FontWeight.bold,
                                  color: colors.primary)),
                          const SizedBox(height: 7),
                          Text(item.meaning,
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                  color: colors.onSurfaceVariant,
                                  height: 1.35,
                                  fontSize: 13)),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  void _showDetails(
      BuildContext context, int number, AllahName item, bool english) {
    final colors = Theme.of(context).colorScheme;
    showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      showDragHandle: true,
      isScrollControlled: true,
      backgroundColor: colors.surface,
      builder: (context) => Padding(
        padding: EdgeInsets.fromLTRB(
            22, 8, 22, 22 + MediaQuery.viewInsetsOf(context).bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('$number', style: TextStyle(color: colors.onSurfaceVariant)),
            const SizedBox(height: 4),
            Text(item.name,
                textAlign: TextAlign.center,
                textDirection: TextDirection.rtl,
                style: TextStyle(
                    fontFamily: 'Amiri',
                    fontSize: 34,
                    fontWeight: FontWeight.bold,
                    color: colors.primary)),
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                  color: colors.surfaceContainerHighest.withValues(alpha: .48),
                  borderRadius: BorderRadius.circular(20),
                  border:
                      Border.all(color: colors.primary.withValues(alpha: .24))),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(english ? 'Meaning' : 'المعنى',
                        style: TextStyle(
                            color: colors.primary,
                            fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    Text(item.meaning,
                        textAlign: TextAlign.start,
                        textDirection: TextDirection.rtl,
                        style: const TextStyle(fontSize: 18, height: 1.65)),
                    const SizedBox(height: 10),
                    Text(
                      english
                          ? 'A concise explanation based on the reviewed reference. Open the reference for its cited verses and further discussion.'
                          : 'هذا شرح موجز للمعنى. يمكن الرجوع إلى المرجع للاطلاع على الشواهد القرآنية ومزيد من التفصيل.',
                      style: TextStyle(
                          color: colors.onSurfaceVariant,
                          fontSize: 13,
                          height: 1.5),
                    ),
                  ]),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () => launchUrl(
                  Uri.parse('https://www.islam.museum/ar/asma/'),
                  mode: LaunchMode.externalApplication),
              icon: const Icon(Icons.open_in_new),
              label: Text(english
                  ? 'Open meaning reference'
                  : 'فتح مرجع المعاني والشواهد'),
            ),
          ],
        ),
      ),
    );
  }
}
