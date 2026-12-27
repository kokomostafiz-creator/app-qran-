import 'package:flutter/material.dart';

import '../app_settings.dart';
import '../data/quran_repository.dart';
import '../l10n.dart';
import '../theme/app_theme.dart';
import 'azkar_screen.dart';
import 'favorites_screen.dart';
import 'history_screen.dart';
import 'more_screen.dart';
import 'prayer_screen.dart';
import 'mushaf_screen.dart';
import 'settings_screen.dart';
import '../data/riwayat.dart';
import '../widgets/coming_soon.dart';
import 'search_screen.dart';
import 'surahs_screen.dart';
import 'wird_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.settings,
    this.embeddedInShell = false,
  });
  final AppSettings settings;
  final bool embeddedInShell;

  void _push(BuildContext context, Widget page) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));

  @override
  Widget build(BuildContext context) {
    final gold = AppColors.gold;
    final repo = QuranRepository.instance;
    final lastPage = settings.lastPage.clamp(1, repo.pages.length);
    final lastSurah =
        repo.surahs[repo.pages[lastPage - 1].verses.first.surah - 1];
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        surfaceTintColor: Colors.transparent,
        toolbarHeight: 72,
        leading: IconButton(
          tooltip: context.tr('settings'),
          icon: const _HeaderIcon(Icons.settings_outlined),
          onPressed: () => _push(context, SettingsScreen(settings: settings)),
        ),
        title: Column(
          children: [
                       Text(settings.userName.isEmpty
                           ? context.tr('app_title')
                           : 'أهلًا، ${settings.userName}',
                style: const TextStyle(
                    fontFamily: 'Amiri',
                    fontSize: 25,
                    fontWeight: FontWeight.bold,
                    color: AppColors.gold)),
            Text('نورٌ لقلبك • وهدى لحياتك',
                style: TextStyle(fontSize: 10, color: cs.onSurfaceVariant)),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'أوقات الصلاة',
            icon: const _HeaderIcon(Icons.notifications_none_rounded),
            onPressed: () => _push(context, const PrayerScreen()),
          ),
          IconButton(
            tooltip: context.tr('bookmarks'),
            icon: const _HeaderIcon(Icons.bookmark_border_rounded),
            onPressed: () => _push(
                context,
                MushafScreen(
                    initialPage: settings.bookmarkPage ?? settings.lastPage)),
          ),
          SizedBox(width: 4),
        ],
      ),
      bottomNavigationBar: embeddedInShell
          ? null
          : NavigationBar(
              selectedIndex: 0,
              onDestinationSelected: (i) {
                switch (i) {
                  case 1:
                    _push(context, const FavoritesScreen());
                    break;
                  case 2:
                    _push(context, const HistoryScreen());
                    break;
                  case 3:
                    _push(context, SettingsScreen(settings: settings));
                    break;
                }
              },
              destinations: [
                NavigationDestination(
                    icon: const Icon(Icons.home_outlined),
                    selectedIcon: Icon(Icons.home_rounded, color: gold),
                    label: context.tr('home')),
                NavigationDestination(
                    icon: const Icon(Icons.favorite_border_rounded),
                    selectedIcon: Icon(Icons.favorite_rounded, color: gold),
                    label: context.tr('favorites')),
                NavigationDestination(
                    icon: const Icon(Icons.history_rounded),
                    selectedIcon: Icon(Icons.history_rounded, color: gold),
                    label: context.tr('history')),
                NavigationDestination(
                    icon: const Icon(Icons.tune_rounded),
                    selectedIcon: Icon(Icons.tune_rounded, color: gold),
                    label: context.tr('settings')),
              ],
            ),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
          children: [
            // Premium welcome / reading hero
            Container(
              padding: const EdgeInsets.fromLTRB(22, 24, 22, 20),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                  colors: Theme.of(context).brightness == Brightness.dark
                      ? const [
                          Color(0xFF080808),
                          Color(0xFF17151B),
                          Color(0xFF0B0A0D)
                        ]
                      : const [
                          Color(0xFF211333),
                          Color(0xFF43265F),
                          Color(0xFF321B50)
                        ],
                ),
                borderRadius: BorderRadius.circular(28),
                border:
                    Border.all(color: gold.withValues(alpha: .85), width: 1.1),
                boxShadow: [
                  BoxShadow(
                      color: AppColors.bgDark.withValues(alpha: .16),
                      blurRadius: 22,
                      offset: const Offset(0, 10))
                ],
              ),
              child: Stack(
                children: [
                  Positioned(
                      left: -14,
                      top: -22,
                      child: Icon(Icons.auto_awesome,
                          size: 118,
                          color: Colors.white.withValues(alpha: .045))),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 11, vertical: 6),
                            decoration: BoxDecoration(
                              color: gold.withValues(alpha: .16),
                              borderRadius: BorderRadius.circular(30),
                              border: Border.all(
                                  color: gold.withValues(alpha: .35)),
                            ),
                            child: const Text(
                                '﴿ وَرَتِّلِ الْقُرْآنَ تَرْتِيلًا ﴾',
                                style: TextStyle(
                                    fontFamily: 'Amiri',
                                    fontSize: 13,
                                    color: AppColors.goldLight)),
                          ),
                          const Spacer(),
                          Icon(Icons.auto_awesome_outlined,
                              color: gold.withValues(alpha: .8), size: 27),
                        ],
                      ),
                      const SizedBox(height: 20),
                      Text(context.tr('app_title'),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                              fontFamily: 'Amiri',
                              fontSize: 34,
                              fontWeight: FontWeight.bold,
                              color: AppColors.gold)),
                      const SizedBox(height: 4),
                      Text(context.tr('tagline'),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                              fontSize: 14, color: AppColors.textLight)),
                      const SizedBox(height: 22),
                      FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: gold,
                          foregroundColor: AppColors.bgDark,
                          minimumSize: const Size(double.infinity, 54),
                          shape: const StadiumBorder(),
                          textStyle: const TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 16),
                        ),
                        onPressed: () => _push(context, const MushafScreen()),
                        icon: const Icon(Icons.menu_book_rounded),
                        label: Text(context.tr('start_reading')),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),

            _SectionHeading(
                title: 'تابع رحلتك مع القرآن',
                trailing: TextButton.icon(
                  onPressed: () =>
                      _push(context, MushafScreen(initialPage: lastPage)),
                  icon: const Icon(Icons.arrow_back_rounded, size: 16),
                  label: const Text('متابعة'),
                )),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surface,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: gold.withValues(alpha: .35)),
                boxShadow: [
                  BoxShadow(
                      color: AppColors.bgDark.withValues(alpha: .035),
                      blurRadius: 14,
                      offset: const Offset(0, 5))
                ],
              ),
              child: Row(
                children: [
                  Container(
                    width: 54,
                    height: 62,
                    decoration: BoxDecoration(
                        color: AppColors.gold.withValues(alpha: .14),
                        borderRadius: BorderRadius.circular(16)),
                    child: Icon(Icons.menu_book_rounded, color: gold, size: 31),
                  ),
                  const SizedBox(width: 13),
                  Expanded(
                      child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(context.tr('continue_reading'),
                          style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Theme.of(context).colorScheme.onSurface,
                              fontSize: 15)),
                      const SizedBox(height: 4),
                      Text('${context.tr('surah')} ${lastSurah.name}',
                          style: TextStyle(
                              color: Theme.of(context).colorScheme.onSurface,
                              fontSize: 13)),
                      Text('${context.tr('page')} $lastPage من 604',
                          style: TextStyle(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant,
                              fontSize: 12)),
                    ],
                  )),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: cs.primary,
                      foregroundColor: cs.onPrimary,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 15, vertical: 12),
                      shape: const StadiumBorder(),
                    ),
                    onPressed: () =>
                        _push(context, MushafScreen(initialPage: lastPage)),
                    child: Text(context.tr('continue_btn')),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 23),

            const _SectionHeading(title: 'اكتشف محتوى التطبيق'),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
               // Give Arabic labels enough vertical room on narrow phones.
               childAspectRatio: 1.22,
              children: [
                _FeatureTile(
                    icon: Icons.auto_stories_rounded,
                    label: context.tr('mushaf_word'),
                    hint: 'السور والآيات',
                    onTap: () => _showMushafOptions(context, settings)),
                _FeatureTile(
                    icon: Icons.favorite_rounded,
                    label: context.tr('home_azkar'),
                    hint: 'أذكار تطمئن القلب',
                    onTap: () => _push(context, const AzkarScreen())),
                _FeatureTile(
                    icon: Icons.headphones_rounded,
                    label: context.tr('listen'),
                    hint: 'استمع إلى التلاوات',
                    onTap: () => _push(context, const SurahsScreen())),
                _FeatureTile(
                    icon: Icons.grid_view_rounded,
                    label: context.tr('more'),
                    hint: 'المزيد من الأدوات',
                    onTap: () => _push(context, const MoreScreen())),
              ],
            ),
            const SizedBox(height: 22),

            Container(
              padding: const EdgeInsets.all(17),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surface,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: gold.withValues(alpha: .35)),
              ),
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () => _push(context, const WirdScreen()),
                child: Row(children: [
                  Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                          color: gold.withValues(alpha: .14),
                          borderRadius: BorderRadius.circular(15)),
                      child: Icon(Icons.track_changes_rounded,
                          color: gold, size: 27)),
                  const SizedBox(width: 13),
                  Expanded(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                        Text('وردك اليومي',
                            style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                                color:
                                    Theme.of(context).colorScheme.onSurface)),
                        const SizedBox(height: 3),
                        Text(
                            settings.wirdDoneToday
                                ? 'أحسنت! أتممت ورد اليوم'
                                : '${settings.wirdStreak} يوم متتالٍ • واصل التقدم',
                            style: TextStyle(
                                fontSize: 12,
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurfaceVariant)),
                      ])),
                  Icon(
                      settings.wirdDoneToday
                          ? Icons.check_circle_rounded
                          : Icons.chevron_left_rounded,
                      color: gold,
                      size: 27),
                ]),
              ),
            ),
            const SizedBox(height: 12),
            Text(context.tr('reading_offline_note'),
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}

class _HeaderIcon extends StatelessWidget {
  const _HeaderIcon(this.icon);
  final IconData icon;
  @override
  Widget build(BuildContext context) => Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
            color: AppColors.gold.withValues(alpha: .12),
            borderRadius: BorderRadius.circular(13)),
        child: Icon(icon, color: AppColors.gold, size: 21),
      );
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({required this.title, this.trailing});
  final String title;
  final Widget? trailing;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Row(children: [
          Container(
              width: 4,
              height: 20,
              decoration: BoxDecoration(
                  color: AppColors.gold,
                  borderRadius: BorderRadius.circular(4))),
          const SizedBox(width: 9),
          Expanded(
              child: Text(title,
                  style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurface,
                      fontWeight: FontWeight.bold,
                      fontSize: 16))),
          if (trailing != null) trailing!,
        ]),
      );
}

class _FeatureTile extends StatelessWidget {
  const _FeatureTile(
      {required this.icon,
      required this.label,
      required this.hint,
      required this.onTap});
  final IconData icon;
  final String label, hint;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Material(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(21),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(21),
          child: Container(
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(21),
              border: Border.all(color: AppColors.gold.withValues(alpha: .30)),
              boxShadow: [
                BoxShadow(
                    color: AppColors.bgDark.withValues(alpha: .025),
                    blurRadius: 12,
                    offset: const Offset(0, 4))
              ],
            ),
            child:
                Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                      color: AppColors.gold.withValues(alpha: .13),
                      borderRadius: BorderRadius.circular(15)),
                  child: Icon(icon, color: AppColors.gold, size: 25)),
              const SizedBox(height: 9),
               Text(label,
                   maxLines: 1,
                   overflow: TextOverflow.ellipsis,
                   style: TextStyle(
                       fontWeight: FontWeight.bold,
                       color: Theme.of(context).colorScheme.onSurface,
                       fontSize: 14)),
               const SizedBox(height: 3),
               Text(hint,
                   maxLines: 1,
                   overflow: TextOverflow.ellipsis,
                   style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                      fontSize: 10),
                  textAlign: TextAlign.center),
            ]),
          ),
        ),
      );
}

void _showMushafOptions(BuildContext context, AppSettings settings) {
  showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    backgroundColor: Theme.of(context).colorScheme.surface,
    shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
    builder: (sheetContext) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 18),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text('القرآن الكريم',
              style: TextStyle(
                  fontFamily: 'Amiri',
                  fontWeight: FontWeight.bold,
                  fontSize: 23,
                  color: Theme.of(sheetContext).colorScheme.onSurface)),
          const SizedBox(height: 10),
          ListTile(
              leading: const Icon(Icons.format_list_numbered_rounded,
                  color: AppColors.gold),
              title: Text(sheetContext.tr('index')),
              onTap: () {
                Navigator.pop(sheetContext);
                Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const SurahsScreen()));
              }),
          ListTile(
              leading: const Icon(Icons.search_rounded, color: AppColors.gold),
              title: Text(sheetContext.tr('search')),
              onTap: () {
                Navigator.pop(sheetContext);
                Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const SearchScreen()));
              }),
          for (final r in riwayat)
            ListTile(
                leading:
                    const Icon(Icons.menu_book_rounded, color: AppColors.gold),
                title: Text(settings.isEnglish ? r.nameEn : r.nameAr),
                subtitle: r.available
                    ? null
                    : Text(settings.isEnglish ? 'Coming soon' : 'قريبًا'),
                onTap: () {
                  Navigator.pop(sheetContext);
                  if (r.available) {
                    Navigator.of(context).push(MaterialPageRoute(
                        builder: (_) =>
                            MushafScreen(initialPage: settings.lastPage)));
                  } else {
                    comingSoon(context);
                  }
                }),
        ]),
      ),
    ),
  );
}
