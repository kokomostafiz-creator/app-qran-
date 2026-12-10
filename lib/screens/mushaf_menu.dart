import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_settings.dart';
import '../data/quran_repository.dart';
import '../l10n.dart';
import 'search_screen.dart';
import 'surahs_screen.dart';

/// Options opened by the "more" button in the mushaf: index, search and copy page text.
Future<void> showMushafMenu(
  BuildContext context,
  int page, {
  required AppSettings settings,
  required ValueChanged<bool> onAutoHideChanged,
}) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (sheetContext) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SwitchListTile(
            secondary: const Icon(Icons.visibility_off_outlined),
            title: Text(sheetContext.tr('toolbar_auto_hide')),
            subtitle: Text(sheetContext.tr('toolbar_auto_hide_hint')),
            value: settings.mushafToolbarAutoHide,
            onChanged: (value) {
              settings.setMushafToolbarAutoHide(value);
              onAutoHideChanged(value);
            },
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Text(sheetContext.tr('mushaf_page_color'),
                      style: Theme.of(sheetContext).textTheme.titleSmall),
                ),
                Wrap(
                  spacing: 8,
                  runSpacing: 2,
                  children: [
                    for (final option in [
                      (MushafPageColor.warm, 'page_warm', 0xFFFFF8E8),
                      (MushafPageColor.white, 'page_white', 0xFFFFFFFF),
                      (MushafPageColor.black, 'page_black', 0xFF000000),
                      (MushafPageColor.ivoryPaper, 'page_ivory', 0xFFFFFCF4),
                      (
                        MushafPageColor.texturedPaper,
                        'page_texture',
                        0xFFF2E6CF
                      ),
                      (MushafPageColor.charcoal, 'page_charcoal', 0xFF17151B),
                    ])
                      ChoiceChip(
                        selected: settings.mushafPageColor == option.$1,
                        onSelected: (_) =>
                            settings.setMushafPageColor(option.$1),
                        avatar: CircleAvatar(
                          backgroundColor: Color(option.$3),
                          radius: 9,
                        ),
                        label: Text(sheetContext.tr(option.$2)),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.format_list_numbered),
            title: Text(sheetContext.tr('index')),
            onTap: () {
              Navigator.pop(sheetContext);
              Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const SurahsScreen()));
            },
          ),
          ListTile(
            leading: const Icon(Icons.search),
            title: Text(sheetContext.tr('search')),
            onTap: () {
              Navigator.pop(sheetContext);
              Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const SearchScreen()));
            },
          ),
          ListTile(
            leading: const Icon(Icons.copy),
            title: Text(sheetContext.tr('copy_page')),
            onTap: () async {
              final text = QuranRepository.instance.pages[page - 1].verses
                  .map((v) => v.text)
                  .join(' ');
              await Clipboard.setData(ClipboardData(text: text));
              if (sheetContext.mounted) Navigator.pop(sheetContext);
              if (context.mounted) {
                ScaffoldMessenger.of(context)
                  ..hideCurrentSnackBar()
                  ..showSnackBar(SnackBar(content: Text(context.tr('copied'))));
              }
            },
          ),
        ],
      ),
    ),
  );
}
