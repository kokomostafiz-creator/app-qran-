import 'package:flutter/material.dart';

import '../app_settings.dart';
import '../l10n.dart';
import '../theme/app_theme.dart';

/// Reading history: the days the daily wird was completed.
class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = SettingsScope.of(context);
    final days = settings.wirdHistory;
    final locale = settings.isEnglish ? 'en' : 'ar';

    return Scaffold(
      appBar: AppBar(title: Text(context.tr('history'))),
      body: Column(
        children: [
          Card(
            child: ListTile(
              leading: Icon(Icons.local_fire_department, color: AppColors.gold),
              title: Text('${settings.wirdStreak} ${context.tr('streak')}'),
              subtitle: Text('${days.length} ${context.tr('wird_days_total')}'),
            ),
          ),
          Expanded(
            child: days.isEmpty
                ? Center(child: Text(context.tr('no_history')))
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                    itemCount: days.length,
                    itemBuilder: (context, i) {
                      final d = days[i];
                      final label = '${d.day}/${d.month}/${d.year}';
                      return Card(
                        child: ListTile(
                          leading: Icon(Icons.check_circle, color: AppColors.gold),
                          title: Text(label),
                          subtitle: Text(locale == 'en' ? 'Wird done' : 'تم قراءة الورد'),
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
