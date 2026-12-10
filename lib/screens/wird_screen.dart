import 'dart:async';

import 'package:flutter/material.dart';

import '../app_settings.dart';
import '../l10n.dart';
import '../services/account_service.dart';
import '../theme/app_theme.dart';
import 'mushaf_screen.dart';

/// Daily wird: mark today's reading and keep the streak of consecutive days.
class WirdScreen extends StatelessWidget {
  const WirdScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = SettingsScope.of(context);
    final gold = AppColors.gold;
    final done = settings.wirdDoneToday;

    return Scaffold(
      appBar: AppBar(title: Text(context.tr('daily_wird'))),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    Icon(Icons.local_fire_department, size: 56, color: gold),
                    const SizedBox(height: 8),
                    Text(
                      '${settings.wirdStreak}',
                      style: TextStyle(fontSize: 48, fontWeight: FontWeight.bold, color: gold),
                    ),
                    Text(context.tr('streak')),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            Text(context.tr('wird_hint'), textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 24),
            FilledButton.icon(
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
              onPressed: done
                  ? null
                  : () async {
                      await settings.markWirdToday();
                      unawaited(AccountService.instance.saveLocalSettings(settings));
                    },
              icon: Icon(done ? Icons.check_circle : Icons.check),
              label: Text(done ? context.tr('wird_done') : context.tr('mark_wird')),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(52)),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => MushafScreen(initialPage: settings.lastPage)),
              ),
              icon: const Icon(Icons.menu_book),
              label: Text(context.tr('read_now')),
            ),
          ],
        ),
      ),
    );
  }
}
