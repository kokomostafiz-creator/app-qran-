import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_settings.dart';
import '../l10n.dart';
import '../data/reciters.dart';
import '../data/home_widget_sync.dart';
import '../notifications.dart';

/// Turns the daily reminder on or off, asks for permission, and (re)schedules it.
Future<void> _applyReminder(BuildContext context, AppSettings settings,
    {required bool on, int? hour, int? minute}) async {
  final title = context.tr('reminder_title');
  final body = context.tr('reminder_body');
  final denied = context.tr('notif_denied');
  final messenger = ScaffoldMessenger.of(context);

  if (on) {
    final allowed = await WirdNotifications.requestPermission();
    if (!allowed) {
      messenger.showSnackBar(SnackBar(content: Text(denied)));
      return;
    }
  }
  await settings.setReminder(on: on, hour: hour, minute: minute);
  if (on) {
    await WirdNotifications.scheduleDaily(
      hour: settings.reminderHour,
      minute: settings.reminderMinute,
      title: title,
      body: body,
    );
  } else {
    await WirdNotifications.cancel();
  }
}

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, required this.settings});

  final AppSettings settings;

  @override
  Widget build(BuildContext context) {
    final gold = Theme.of(context).colorScheme.primary;

    return ListenableBuilder(
      listenable: settings,
      builder: (context, _) => Scaffold(
        appBar: AppBar(title: Text(context.tr('settings'))),
        body: ListView(
          padding: const EdgeInsets.all(12),
           children: [
             _SettingsSectionTitle(title: context.tr('appearance')),
             Card(
              child: SwitchListTile(
                secondary: Icon(Icons.dark_mode_outlined, color: gold),
                title: Text(context.tr('appearance')),
                subtitle: Text(context.tr('dark_mode')),
                value: settings.darkMode,
                onChanged: (v) async {
                  await settings.setDarkMode(v);
                  await HomeWidgetSync.update(settings.lastPage,
                      darkMode: v, amoled: settings.amoled);
                },
              ),
            ),
             _SettingsSectionTitle(title: context.tr('mushaf_word')),
             Card(
              child: SwitchListTile(
                secondary: Icon(Icons.brightness_2_outlined, color: gold),
                title: Text(context.tr('amoled')),
                value: settings.amoled,
                onChanged: settings.darkMode
                    ? (v) async {
                        await settings.setAmoled(v);
                        await HomeWidgetSync.update(settings.lastPage,
                            darkMode: settings.darkMode, amoled: v);
                      }
                    : null,
              ),
            ),
             _SettingsSectionTitle(title: context.tr('recitation')),
             Card(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      Icon(Icons.text_fields, color: gold),
                      const SizedBox(width: 12),
                      Text(context.tr('font_size'),
                          style: const TextStyle(fontWeight: FontWeight.bold)),
                      const Spacer(),
                      Text(settings.fontSize.round().toString()),
                    ]),
                    Slider(
                      min: AppSettings.minFontSize,
                      max: AppSettings.maxFontSize,
                      value: settings.fontSize,
                      onChanged: (v) => settings.setFontSize(v),
                    ),
                  ],
                ),
              ),
            ),
             _SettingsSectionTitle(title: context.tr('notifications')),
             Card(
              child: ListTile(
                leading: Icon(Icons.font_download_outlined, color: gold),
                title: Text(context.tr('text_style')),
                trailing: const Icon(Icons.chevron_left),
                onTap: () => showDialog<void>(
                  context: context,
                  builder: (ctx) => SimpleDialog(
                    title: Text(ctx.tr('text_style')),
                    children: [
                      SimpleDialogOption(
                        onPressed: () {
                          settings.setTextFont('amiri');
                          Navigator.pop(ctx);
                        },
                        child: Text(
                            settings.isEnglish
                                ? 'Amiri (classic)'
                                : 'أميري (كلاسيكي)',
                            style: const TextStyle(
                                fontFamily: 'Amiri', fontSize: 18)),
                      ),
                      SimpleDialogOption(
                        onPressed: () {
                          settings.setTextFont('plex');
                          Navigator.pop(ctx);
                        },
                        child: Text(
                            settings.isEnglish
                                ? 'IBM Plex Arabic (modern)'
                                : 'IBM Plex عربي (حديث)',
                            style: const TextStyle(
                                fontFamily: 'IBMPlexArabic', fontSize: 18)),
                      ),
                      SimpleDialogOption(
                        onPressed: () {
                          settings.setTextFont('tajawal');
                          Navigator.pop(ctx);
                        },
                        child: Text(
                            settings.isEnglish
                                ? 'Tajawal (clean)'
                                : 'تجوال (واضح)',
                            style: const TextStyle(
                                fontFamily: 'Tajawal', fontSize: 18)),
                      ),
                      SimpleDialogOption(
                        onPressed: () {
                          settings.setTextFont('cairo');
                          Navigator.pop(ctx);
                        },
                        child: Text(
                            settings.isEnglish
                                ? 'Cairo (modern)'
                                : 'القاهرة (عصري)',
                            style: const TextStyle(
                                fontFamily: 'Cairo', fontSize: 18)),
                      ),
                    ],
                  ),
                ),
              ),
            ),
             _SettingsSectionTitle(title: context.tr('language')),
             Card(
              child: ListTile(
                leading: Icon(Icons.headphones, color: gold),
                title: Text(context.tr('recitation')),
                subtitle: Text(reciterById(settings.reciterId)
                    .localizedName(settings.isEnglish)),
                trailing: const Icon(Icons.chevron_left),
                onTap: () => showDialog<void>(
                  context: context,
                  builder: (ctx) => SimpleDialog(
                    title: Text(ctx.tr('recitation')),
                    children: [
                      for (final r in reciters)
                        SimpleDialogOption(
                          onPressed: () {
                            settings.setReciter(r.id);
                            Navigator.pop(ctx);
                          },
                          child: Text(r.localizedName(settings.isEnglish)),
                        ),
                    ],
                  ),
                ),
              ),
            ),
            Card(
              child: SwitchListTile(
                secondary: Icon(Icons.notifications_outlined, color: gold),
                title: Text(context.tr('wird_reminder')),
                subtitle: Text(settings.reminderOn
                    ? TimeOfDay(
                            hour: settings.reminderHour,
                            minute: settings.reminderMinute)
                        .format(context)
                    : context.tr('notifications')),
                value: settings.reminderOn,
                onChanged: (v) => _applyReminder(context, settings, on: v),
              ),
            ),
             Card(
               child: ListTile(
                 leading: Icon(Icons.schedule, color: gold),
                title: Text(context.tr('reminder_time')),
                trailing: const Icon(Icons.chevron_left),
                enabled: settings.reminderOn,
                onTap: () async {
                  final picked = await showTimePicker(
                    context: context,
                    initialTime: TimeOfDay(
                        hour: settings.reminderHour,
                        minute: settings.reminderMinute),
                  );
                  if (picked == null || !context.mounted) return;
                  await _applyReminder(context, settings,
                      on: true, hour: picked.hour, minute: picked.minute);
                 },
               ),
             ),
             Card(
               child: ListTile(
                 leading: Icon(Icons.access_time_filled, color: gold),
                 title: Text(context.tr('prayer_settings')),
                 subtitle: Text(
                     '${context.tr('calculation_method')}: ${_prayerMethodLabel(settings.prayerMethod, settings.isEnglish)}\n'
                     '${context.tr('madhhab')}: ${settings.prayerMadhhab == 0 ? context.tr('shafi') : context.tr('hanafi')}'),
                 isThreeLine: true,
                 trailing: const Icon(Icons.chevron_left),
                 onTap: () => _showPrayerSettings(context, settings),
               ),
             ),
             Card(
              child: ListTile(
                leading: Icon(Icons.translate, color: gold),
                title: Text(context.tr('language')),
                trailing: SegmentedButton<AppLanguage>(
                  segments: [
                    ButtonSegment(
                        value: AppLanguage.arabic,
                        label: Text(context.tr('arabic'))),
                    ButtonSegment(
                        value: AppLanguage.english,
                        label: Text(context.tr('english'))),
                  ],
                  selected: {settings.language},
                  onSelectionChanged: (s) => settings.setLanguage(s.first),
                ),
              ),
            ),
             Card(
               child: ListTile(
                 leading: Icon(Icons.widgets_outlined, color: gold),
                title: Text(settings.isEnglish
                    ? 'Add home screen widget'
                    : 'إضافة ويدجت للشاشة الرئيسية'),
                subtitle: Text(settings.isEnglish
                    ? 'Show your last surah and page on the home screen'
                    : 'اعرض آخر سورة وصفحة وصلت إليهما على الشاشة الرئيسية'),
                trailing: const Icon(Icons.add_circle_outline_rounded),
                 onTap: () => _requestWidgetPin(context, settings.isEnglish),
               ),
             ),
             Card(
               child: ListTile(
                 leading: Icon(Icons.access_time_filled, color: gold),
                 title: Text(settings.isEnglish
                     ? 'Add prayer times widget'
                     : 'إضافة ويدجت مواقيت الصلاة'),
                 subtitle: Text(settings.isEnglish
                     ? 'Show the next prayer and today’s times'
                     : 'عرض الصلاة القادمة ومواقيت اليوم'),
                 trailing: const Icon(Icons.add_circle_outline_rounded),
                 onTap: () => _requestWidgetPin(
                     context, settings.isEnglish, prayerOnly: true),
               ),
             ),
          ],
        ),
      ),
    );
  }
}

String _prayerMethodLabel(int method, bool english) {
  switch (method) {
    case 2:
      return english ? 'ISNA' : 'رابطة العالم الإسلامي بأمريكا';
    case 3:
      return english ? 'Muslim World League' : 'رابطة العالم الإسلامي';
    case 5:
      return english ? 'Egyptian General Authority' : 'الهيئة المصرية';
    case 4:
    default:
      return english ? 'Umm al-Qura' : 'أم القرى';
  }
}

Future<void> _showPrayerSettings(
    BuildContext context, AppSettings settings) async {
  final result = await showDialog<(int, int)?>(
    context: context,
    builder: (dialogContext) => SimpleDialog(
      title: Text(context.tr('prayer_settings')),
      children: [
        for (final method in [4, 3, 5, 2])
          RadioListTile<int>(
            value: method,
            groupValue: settings.prayerMethod,
            title: Text(_prayerMethodLabel(method, settings.isEnglish)),
            onChanged: (value) {
              if (value != null) {
                Navigator.pop(
                    dialogContext, (value, settings.prayerMadhhab));
              }
            },
          ),
        const Divider(),
        RadioListTile<int>(
          value: 0,
          groupValue: settings.prayerMadhhab,
          title: Text(context.tr('shafi')),
          onChanged: (value) {
            if (value != null) {
              Navigator.pop(
                  dialogContext, (settings.prayerMethod, value));
            }
          },
        ),
        RadioListTile<int>(
          value: 1,
          groupValue: settings.prayerMadhhab,
          title: Text(context.tr('hanafi')),
          onChanged: (value) {
            if (value != null) {
              Navigator.pop(
                  dialogContext, (settings.prayerMethod, value));
            }
          },
        ),
      ],
    ),
  );
  if (result != null) {
    await settings.setPrayerSettings(method: result.$1, madhhab: result.$2);
  }
}

class _SettingsSectionTitle extends StatelessWidget {
  const _SettingsSectionTitle({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(8, 18, 8, 6),
        child: Text(
          title,
          style: TextStyle(
            color: Theme.of(context).colorScheme.primary,
            fontWeight: FontWeight.bold,
            fontSize: 14,
          ),
        ),
      );
}

Future<void> _requestWidgetPin(BuildContext context, bool english,
    {bool prayerOnly = false}) async {
  final messenger = ScaffoldMessenger.of(context);
  try {
    final size = await showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text(english ? 'Choose a widget size' : 'اختر حجم الودجت'),
        children: [
          if (!prayerOnly) SimpleDialogOption(
            onPressed: () => Navigator.pop(context, 'small'),
            child: Text(english
                ? 'Small · last surah and page'
                : 'صغيرة · آخر سورة ورقم الصفحة'),
          ),
          if (!prayerOnly) SimpleDialogOption(
            onPressed: () => Navigator.pop(context, 'medium'),
            child: Text(english
                ? 'Medium · reading and Khatma progress'
                : 'متوسطة · آخر قراءة وتقدم الختمة'),
          ),
          if (!prayerOnly) SimpleDialogOption(
            onPressed: () => Navigator.pop(context, 'wide'),
            child: Text(english
                ? 'Wide · quick reading shortcut'
                : 'شريط عريض · اختصار سريع للمصحف'),
          ),
          if (prayerOnly)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, 'prayer'),
              child: Text(english
                  ? 'Prayer times'
                  : 'مواقيت الصلاة'),
            ),
        ],
      ),
    );
    if (size == null || !context.mounted) return;
    final channel = const MethodChannel('quran_app/home_widget');
    final requested = await channel.invokeMethod<bool>(
        size == 'prayer' ? 'requestPrayerPin' : 'requestPin',
        size == 'prayer' ? null : <String, Object>{'size': size});
    if (!context.mounted) return;
    final message = requested == true
        ? (english
            ? 'Confirm “Add” in the launcher dialog to place the widget.'
            : 'أكد «إضافة» في نافذة الشاشة الرئيسية لوضع الودجت.')
        : (english
            ? 'This launcher does not support in-app widget adding. Long-press the home screen, open Widgets, then choose Quran.'
            : 'مشغّل الشاشة لا يدعم الإضافة من هنا. اضغط مطولًا على الشاشة الرئيسية، ثم الأدوات، واختر القرآن.');
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  } on PlatformException catch (error) {
    if (!context.mounted) return;
    messenger.showSnackBar(SnackBar(
        content: Text(english
            ? 'Could not open widget request: ${error.message ?? 'unknown error'}'
            : 'تعذّر فتح طلب إضافة الودجت: ${error.message ?? 'خطأ غير معروف'}')));
  } on MissingPluginException {
    if (!context.mounted) return;
    messenger.showSnackBar(SnackBar(
        content: Text(english
            ? 'Widget adding is available on Android only.'
            : 'إضافة الودجت متاحة على أندرويد فقط.')));
  }
}
