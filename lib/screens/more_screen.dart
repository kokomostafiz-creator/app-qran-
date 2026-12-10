import 'package:flutter/material.dart';

import '../l10n.dart';
import '../theme/app_theme.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../config.dart';

import '../app_settings.dart';
import 'qibla_screen.dart';
import 'tafsir_screen.dart';
import 'prayer_screen.dart';
import 'azkar_timer_screen.dart';
import 'activity_screen.dart';
import 'tasbeeh_screen.dart';
import 'azkar_screen.dart';
import 'khatma_screen.dart';
import 'asma_ul_husna_screen.dart';
import 'account_screen.dart';

/// "More" page: grid of extra services from the design.
class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final settings = SettingsScope.of(context);

    void showAbout() {
      showDialog<void>(
        context: context,
        builder: (ctx) => Dialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          child: ConstrainedBox(
            constraints:
                BoxConstraints(maxHeight: MediaQuery.sizeOf(ctx).height * .82),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        colors: [
                          AppColors.goldLight,
                          AppColors.gold,
                          colors.surface
                        ],
                      ),
                    ),
                    child: const Icon(Icons.menu_book,
                        size: 36, color: AppColors.goldLight),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    ctx.tr('app_title'),
                    style: const TextStyle(
                        fontFamily: 'Amiri',
                        fontSize: 24,
                        fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                    decoration: BoxDecoration(
                      color: colors.primary.withValues(alpha: .12),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '${ctx.tr('about_version')} $appVersionName',
                      style: TextStyle(
                          color: colors.primary, fontWeight: FontWeight.w600),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(ctx.tr('about_text'),
                      textAlign: TextAlign.center,
                      style: const TextStyle(height: 1.65)),
                  const SizedBox(height: 18),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                        vertical: 12, horizontal: 16),
                    decoration: BoxDecoration(
                      color: colors.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.gold),
                    ),
                    child: Column(
                      children: [
                        Text(ctx.tr('developed_by'),
                            style: const TextStyle(
                                color: AppColors.gold, fontSize: 12)),
                        const SizedBox(height: 4),
                        InkWell(
                          onTap: facebookUrl.isEmpty
                              ? null
                              : () => launchUrl(Uri.parse(facebookUrl),
                                  mode: LaunchMode.externalApplication),
                          child: Text(
                            'Abdullah Khaled Ahmed',
                            textDirection: TextDirection.ltr,
                            style: TextStyle(
                                color: colors.onSurface,
                                fontSize: 17,
                                fontWeight: FontWeight.bold),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: Text(ctx.tr('done')),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    final items = <_MoreItem>[
      _MoreItem(
          Icons.account_circle_outlined,
          context.tr('account'),
          () => Navigator.of(context).push(MaterialPageRoute(
              builder: (_) => const AccountScreen()))),
      _MoreItem(
          Icons.auto_stories,
          context.tr('tafsir'),
          () => Navigator.of(context).push(MaterialPageRoute(
              builder: (_) =>
                  TafsirScreen(page: SettingsScope.of(context).lastPage)))),
      _MoreItem(Icons.volunteer_activism, context.tr('home_azkar'), () {
        Navigator.of(context)
            .push(MaterialPageRoute(builder: (_) => const AzkarScreen()));
      }),
      _MoreItem(
          Icons.access_time,
          context.tr('prayer_times'),
          () => Navigator.of(context)
              .push(MaterialPageRoute(builder: (_) => const PrayerScreen()))),
      _MoreItem(
          Icons.adjust,
          SettingsScope.of(context).isEnglish ? 'Tasbeeh' : 'المسبحة',
          () => Navigator.of(context)
              .push(MaterialPageRoute(builder: (_) => const TasbeehScreen()))),
      _MoreItem(
          Icons.alarm,
          SettingsScope.of(context).isEnglish ? 'Azkar timer' : 'مؤقت الأذكار',
          () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const AzkarTimerScreen()))),
      _MoreItem(
          Icons.insights,
          SettingsScope.of(context).isEnglish ? 'My activity' : 'نشاطي',
          () => Navigator.of(context)
              .push(MaterialPageRoute(builder: (_) => const ActivityScreen()))),
      _MoreItem(
          Icons.auto_stories_rounded,
          SettingsScope.of(context).isEnglish ? 'My Khatma' : 'ختمتي',
          () => Navigator.of(context)
              .push(MaterialPageRoute(builder: (_) => const KhatmaScreen()))),
      _MoreItem(
          Icons.star_outline_rounded,
          SettingsScope.of(context).isEnglish
              ? 'The 99 Names'
              : 'أسماء الله الحسنى',
          () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const AsmaUlHusnaScreen()))),
      _MoreItem(
          Icons.explore,
          context.tr('qibla'),
          () => Navigator.of(context)
              .push(MaterialPageRoute(builder: (_) => const QiblaScreen()))),
      _MoreItem(Icons.info_outline, context.tr('about'), showAbout),
      _MoreItem(Icons.share, context.tr('share_app'), () => _shareApp(context)),
    ];

    return Scaffold(
      appBar: AppBar(title: Text(context.tr('more'))),
      body: GridView.count(
        padding: const EdgeInsets.all(16),
        crossAxisCount: 2,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        children: [
          for (final item in items)
            Card(
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: item.onTap,
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _MoreIconBadge(
                        icon: item.icon,
                        dark: settings.darkMode,
                        amoled: settings.amoled,
                      ),
                      const SizedBox(height: 8),
                      Text(item.label,
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontWeight: FontWeight.bold)),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _MoreItem {
  const _MoreItem(this.icon, this.label, this.onTap);

  final IconData icon;
  final String label;
  final VoidCallback onTap;
}

class _MoreIconBadge extends StatelessWidget {
  const _MoreIconBadge({
    required this.icon,
    required this.dark,
    required this.amoled,
  });

  final IconData icon;
  final bool dark;
  final bool amoled;

  @override
  Widget build(BuildContext context) {
    final base = dark
        ? (amoled ? Colors.black : const Color(0xFF211F1B))
        : const Color(0xFFFFFEF8);
    final highlight = dark
        ? (amoled ? const Color(0xFF16130C) : const Color(0xFF353025))
        : const Color(0xFFF0E4C3);
    final border = dark
        ? AppColors.gold.withValues(alpha: amoled ? .52 : .38)
        : const Color(0xFFE5D8B4);
    final iconColor = dark ? AppColors.goldLight : const Color(0xFFA7802E);

    return Container(
      width: 56,
      height: 56,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [base, highlight],
        ),
        border: Border.all(color: border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: dark ? .28 : .10),
            blurRadius: 7,
            offset: const Offset(0, 4),
          ),
          BoxShadow(
            color: Colors.white.withValues(alpha: dark ? .035 : .85),
            blurRadius: 1,
            offset: const Offset(0, -1),
          ),
        ],
      ),
      child: Icon(icon, size: 29, color: iconColor),
    );
  }
}

void _shareApp(BuildContext context) {
  final english = SettingsScope.of(context).isEnglish;
  final text = english
      ? 'Quran app: free, offline, no ads.'
      : 'تطبيق القرآن الكريم، مجاني وبدون إعلانات ويعمل أوفلاين.';
  Share.share(text);
}
