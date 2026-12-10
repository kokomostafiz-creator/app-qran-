import 'package:flutter/material.dart';

import '../app_settings.dart';
import '../data/khatma.dart';
import '../data/home_widget_sync.dart';

class KhatmaScreen extends StatefulWidget {
  const KhatmaScreen({super.key});

  @override
  State<KhatmaScreen> createState() => _KhatmaScreenState();
}

class _KhatmaScreenState extends State<KhatmaScreen> {
  late Future<KhatmaPlan?> _plan;

  @override
  void initState() {
    super.initState();
    _plan = Khatma.load();
  }

  Future<void> _reload() async {
    final next = Khatma.load();
    setState(() => _plan = next);
    try {
      await next;
    } catch (_) {
      // FutureBuilder displays the error state and keeps the retry button available.
    }
  }

  Future<DateTime?> _chooseTarget({DateTime? initial}) async {
    final now = DateTime.now();
    return showDatePicker(
      context: context,
      initialDate: initial ?? now.add(const Duration(days: 30)),
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: now.add(const Duration(days: 3650)),
      helpText: SettingsScope.of(context).isEnglish
          ? 'Choose your khatma target date'
          : 'اختر موعد إتمام الختمة',
    );
  }

  Future<void> _startOrChangeTarget({DateTime? initial}) async {
    final lastPage = SettingsScope.of(context).lastPage;
    final target = await _chooseTarget(initial: initial);
    if (target == null) return;
    final existing = await _plan;
    if (existing == null) {
      await Khatma.start(target);
    } else {
      // Changing only the target preserves all progress.
      final prefsPlan = KhatmaPlan(
        startDate: existing.startDate,
        targetDate: target,
        readPages: existing.readPages,
      );
      await Khatma.updateTarget(prefsPlan.targetDate);
    }
    await HomeWidgetSync.update(lastPage);
    await _reload();
  }

  Future<void> _finish() async {
    final settings = SettingsScope.of(context);
    final english = settings.isEnglish;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(english ? 'Finish this khatma?' : 'إنهاء الختمة الحالية؟'),
        content: Text(english
            ? 'Your saved progress will remain in the activity log.'
            : 'سيظل سجل الصفحات التي قرأتها محفوظًا في سجل النشاط.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(english ? 'Cancel' : 'إلغاء')),
          FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(english ? 'Finish' : 'إنهاء')),
        ],
      ),
    );
    if (confirmed == true) {
      await Khatma.finish();
      await HomeWidgetSync.update(settings.lastPage);
      await _reload();
    }
  }

  @override
  Widget build(BuildContext context) {
    final english = SettingsScope.of(context).isEnglish;
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: Text(english ? 'My Khatma' : 'ختمتي')),
      body: FutureBuilder<KhatmaPlan?>(
        future: _plan,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.storage_outlined,
                        size: 52, color: colors.primary),
                    const SizedBox(height: 14),
                    Text(
                      english
                          ? 'Could not load your saved khatma on this device.'
                          : 'تعذّر تحميل الختمة المحفوظة على هذا الجهاز.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      onPressed: _reload,
                      icon: const Icon(Icons.refresh),
                      label: Text(english ? 'Try again' : 'إعادة المحاولة'),
                    ),
                  ],
                ),
              ),
            );
          }
          final plan = snapshot.data;
          if (plan == null) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.menu_book_rounded,
                        size: 64, color: colors.primary),
                    const SizedBox(height: 16),
                    Text(
                      english
                          ? 'Start a khatma and choose when you would like to finish.'
                          : 'ابدأ ختمة وحدد الموعد الذي ترغب في إتمامها فيه.',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 20),
                    FilledButton.icon(
                      onPressed: _startOrChangeTarget,
                      icon: const Icon(Icons.add),
                      label: Text(english ? 'Start a khatma' : 'ابدأ ختمة'),
                    ),
                  ],
                ),
              ),
            );
          }
          final done = Khatma.pageCount - plan.remainingPages;
          final target = plan.targetDate;
          final date = '${target.day}/${target.month}/${target.year}';
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      colors.primary.withValues(alpha: .24),
                      colors.surface
                    ],
                    begin: Alignment.topRight,
                    end: Alignment.bottomLeft,
                  ),
                  borderRadius: BorderRadius.circular(24),
                  border:
                      Border.all(color: colors.primary.withValues(alpha: .35)),
                ),
                child: Column(
                  children: [
                    Text(english ? 'Khatma progress' : 'تقدم الختمة',
                        style: Theme.of(context).textTheme.titleLarge),
                    const SizedBox(height: 18),
                    SizedBox(
                      width: 164,
                      height: 164,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          SizedBox.expand(
                            child: CircularProgressIndicator(
                              value: plan.progress.clamp(0, 1).toDouble(),
                              strokeWidth: 12,
                              strokeCap: StrokeCap.round,
                              backgroundColor:
                                  colors.primary.withValues(alpha: .14),
                            ),
                          ),
                          Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text('$done / ${Khatma.pageCount}',
                                  style: const TextStyle(
                                      fontSize: 23,
                                      fontWeight: FontWeight.bold)),
                              Text(english ? 'pages' : 'صفحة'),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      english
                          ? '${plan.remainingPages} pages remain'
                          : 'متبقي ${plan.remainingPages} صفحة',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Card(
                child: ListTile(
                  leading: Icon(Icons.today, color: colors.primary),
                  title:
                      Text(english ? 'Daily reading target' : 'المطلوب يوميًا'),
                  subtitle: Text(english
                      ? 'About ${plan.pagesPerDay(DateTime.now())} pages a day'
                      : 'حوالي ${plan.pagesPerDay(DateTime.now())} صفحة يوميًا'),
                  trailing: Text(date, textDirection: TextDirection.ltr),
                ),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () => _startOrChangeTarget(initial: target),
                icon: const Icon(Icons.event),
                label: Text(
                    english ? 'Change target date' : 'تغيير الموعد المستهدف'),
              ),
              const SizedBox(height: 8),
              TextButton.icon(
                onPressed: _finish,
                icon: const Icon(Icons.check_circle_outline),
                label: Text(english ? 'Finish this khatma' : 'إنهاء الختمة'),
              ),
              const SizedBox(height: 10),
              Text(
                english
                    ? 'A page is counted once after it stays open for 5 seconds.'
                    : 'تُحسب الصفحة مرة واحدة بعد بقائها مفتوحة لمدة 5 ثوانٍ.',
                textAlign: TextAlign.center,
                style: TextStyle(color: colors.onSurfaceVariant, fontSize: 12),
              ),
            ],
          );
        },
      ),
    );
  }
}
