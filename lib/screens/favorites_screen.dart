import 'dart:async';

import 'package:flutter/material.dart';

import '../app_settings.dart';
import '../data/quran_repository.dart';
import '../l10n.dart';
import '../services/account_service.dart';
import '../theme/app_theme.dart';
import 'mushaf_screen.dart';

/// Bookmarked mushaf pages.
class FavoritesScreen extends StatelessWidget {
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = SettingsScope.of(context);
    final repo = QuranRepository.instance;
    final pages = settings.bookmarks;

    return Scaffold(
      appBar: AppBar(title: Text(context.tr('favorites'))),
      body: pages.isEmpty
          ? Center(child: Text(context.tr('no_bookmarks')))
          : ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: pages.length,
              itemBuilder: (context, i) {
                final page = pages[i];
                final surah =
                    repo.surahs[repo.pages[page - 1].verses.first.surah - 1];
                return Card(
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: AppColors.gold,
                      child: Icon(Icons.bookmark,
                          color: Theme.of(context).colorScheme.onPrimary),
                    ),
                    title: Text('${context.tr('surah')} ${surah.name}'),
                    subtitle: Text(
                        '${context.tr('page')} $page / ${repo.pages.length}'),
                    trailing: IconButton(
                      tooltip: context.tr('remove'),
                      icon: const Icon(Icons.delete_outline),
                       onPressed: () async {
                         await settings.removeBookmark(page);
                         unawaited(AccountService.instance.saveLocalSettings(settings));
                       },
                    ),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                          builder: (_) => MushafScreen(initialPage: page)),
                    ),
                  ),
                );
              },
            ),
    );
  }
}
