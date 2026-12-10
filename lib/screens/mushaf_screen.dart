import 'dart:async';

import 'package:flutter/material.dart';

import '../data/activity.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

import '../app_settings.dart';
import '../services/account_service.dart';
import '../data/mushaf_layout.dart';
import '../data/khatma.dart';
import '../data/home_widget_sync.dart';
import '../data/quran_repository.dart';
import '../data/tafsir.dart';
import '../data/word_meanings.dart';
import '../l10n.dart';
import '../mushaf_fonts.dart';
import '../theme/app_theme.dart';
import 'audio_screen.dart';
import 'mushaf_menu.dart';
import 'tafsir_screen.dart';
import 'settings_screen.dart';

const _linesPerPage = 15;

/// Madani Mushaf, 604 pages (Hafs).
/// Text is drawn line by line with the QCF page fonts (mushaf-v2) from assets/data/mushaf_layout.json.
/// The page frame and the surah-name box are the hafs-adi artwork from the quran-assets repo (assets/ornaments).
class MushafScreen extends StatefulWidget {
  const MushafScreen({super.key, this.initialPage = 1});

  final int initialPage;

  @override
  State<MushafScreen> createState() => _MushafScreenState();
}

class _MushafScreenState extends State<MushafScreen> {
  late final PageController _controller;
  late final ValueNotifier<int> _currentPage;
  String? _selectedVerseKey;
  Timer? _khatmaPageTimer;
  Timer? _toolbarTimer;
  bool _toolbarVisible = true;
  bool? _toolbarAutoHide;

  @override
  void initState() {
    super.initState();
    _currentPage = ValueNotifier<int>(widget.initialPage);
    _controller = PageController(initialPage: widget.initialPage - 1);
    _scheduleKhatmaPage(widget.initialPage);
    unawaited(_syncHomeWidget(widget.initialPage));
  }

  @override
  void dispose() {
    _controller.dispose();
    _currentPage.dispose();
    _khatmaPageTimer?.cancel();
    _toolbarTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final repo = QuranRepository.instance;
    final settings = SettingsScope.of(context);
    _syncToolbarAutoHide(settings.mushafToolbarAutoHide);
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        foregroundColor: Theme.of(context).colorScheme.onSurface,
        title: ValueListenableBuilder<int>(
          valueListenable: _currentPage,
          builder: (context, pageNumber, _) {
            final page = repo.pages[pageNumber - 1];
            final surah = repo.surahs[page.verses.first.surah - 1];
            return Column(
              children: [
                Text(surah.name,
                    style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).colorScheme.onSurface)),
                Text('${context.tr('page')} $pageNumber',
                    style: TextStyle(
                        fontSize: 12,
                        color: Theme.of(context).colorScheme.onSurfaceVariant)),
              ],
            );
          },
        ),
        actions: [
          IconButton(
            tooltip: context.tr(settings.mushafTextMode
                ? 'fixed_mushaf_mode'
                : 'text_reading_mode'),
            icon: Icon(settings.mushafTextMode
                ? Icons.auto_stories_outlined
                : Icons.text_fields_rounded),
            onPressed: () =>
                settings.setMushafTextMode(!settings.mushafTextMode),
          ),
        ],
      ),
      body: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: _toggleToolbarFromPage,
        child: Stack(
          children: [
            PageView.builder(
              controller: _controller,
              allowImplicitScrolling: true,
              pageSnapping: true,
              itemCount: repo.pages.length,
              onPageChanged: (index) {
                _currentPage.value = index + 1;
                settings.setLastPage(index + 1);
                unawaited(AccountService.instance.saveLocalSettings(settings));
                unawaited(_syncHomeWidget(index + 1));
                Activity.addPage();
                _scheduleKhatmaPage(index + 1);
              },
              itemBuilder: (context, index) {
                void onVerseTap(Verse verse) {
                  setState(
                      () => _selectedVerseKey = '${verse.surah}:${verse.ayah}');
                  _showVerseActions(context, verse, index + 1);
                }

                final page = settings.mushafTextMode
                    ? _MushafTextPageView(
                        page: repo.pages[index],
                        fontSize: settings.fontSize,
                        pageColor: settings.mushafPageColor,
                        onVerseTap: onVerseTap,
                      )
                    : _MushafPageView(
                        page: repo.pages[index],
                        fontSize: AppSettings.defaultFontSize,
                        pageColor: settings.mushafPageColor,
                        selectedVerseKey: _selectedVerseKey,
                        onVerseTap: onVerseTap,
                      );
                return RepaintBoundary(child: page);
              },
            ),
          ],
        ),
      ),
      bottomNavigationBar: IgnorePointer(
        ignoring: !_toolbarVisible,
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 180),
          opacity: _toolbarVisible ? 1 : 0,
          child: BottomAppBar(
            color: Theme.of(context).brightness == Brightness.dark
                ? Colors.black
                : AppColors.greenDeep,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _BarButton(
                    icon: Icons.format_list_bulleted_rounded,
                    label: 'الآيات',
                    onTap: () => _showPageAyat(context, _currentPage.value)),
                _BarButton(
                    icon: Icons.more_horiz,
                    label: context.tr('more'),
                    onTap: () => showMushafMenu(
                          context,
                          _currentPage.value,
                          settings: settings,
                          onAutoHideChanged: _setToolbarAutoHide,
                        )),
                _BarButton(
                  icon: Icons.bookmark_outline,
                  label: context.tr('bookmark'),
                  onTap: () {
                    unawaited(settings.setBookmark(_currentPage.value));
                    unawaited(AccountService.instance.saveLocalSettings(settings));
                    ScaffoldMessenger.of(context)
                      ..hideCurrentSnackBar()
                      ..showSnackBar(SnackBar(
                          content: Text(
                              '${context.tr('bookmark_saved')} (${_currentPage.value})')));
                  },
                ),
                _BarButton(
                  icon: Icons.menu_book_outlined,
                  label: context.tr('tafsir'),
                  onTap: () => Navigator.of(context).push(MaterialPageRoute(
                      builder: (_) => TafsirScreen(page: _currentPage.value))),
                ),
                _BarButton(
                  icon: Icons.tune,
                  label: context.tr('settings'),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                        builder: (_) => SettingsScreen(settings: settings)),
                  ),
                ),
                IconButton.filled(
                  icon: const Icon(Icons.play_arrow),
                  tooltip: context.tr('listen'),
                  onPressed: () {
                    final current = repo.pages[_currentPage.value - 1];
                    final surah = repo.surahs[current.verses.first.surah - 1];
                    showModalBottomSheet<void>(
                      context: context,
                      useSafeArea: true,
                      showDragHandle: true,
                      backgroundColor: Theme.of(context).colorScheme.surface,
                      isScrollControlled: false,
                      shape: const RoundedRectangleBorder(
                        borderRadius:
                            BorderRadius.vertical(top: Radius.circular(24)),
                      ),
                      builder: (_) => AudioScreen(
                        surahId: surah.id,
                        page: _currentPage.value,
                        startAyah: current.verses.first.ayah,
                        initialMode: RangeMode.page,
                        mushafOverlay: true,
                        onVerseChanged: (verse, page) {
                          if (!mounted) return;
                          if (page != _currentPage.value &&
                              _controller.hasClients) {
                            _controller.jumpToPage(page - 1);
                          }
                          setState(() => _selectedVerseKey =
                              '${verse.surah}:${verse.ayah}');
                        },
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _syncToolbarAutoHide(bool enabled) {
    if (_toolbarAutoHide == enabled) return;
    _toolbarAutoHide = enabled;
    if (enabled) {
      _showToolbarAndScheduleHide();
    } else {
      _toolbarTimer?.cancel();
      _toolbarVisible = true;
    }
  }

  void _setToolbarAutoHide(bool enabled) {
    if (!mounted) return;
    setState(() {
      _toolbarAutoHide = enabled;
      _toolbarVisible = true;
    });
    if (enabled) {
      _showToolbarAndScheduleHide();
    } else {
      _toolbarTimer?.cancel();
    }
  }

  void _showToolbarAndScheduleHide() {
    _toolbarTimer?.cancel();
    if (!_toolbarVisible && mounted) setState(() => _toolbarVisible = true);
    _toolbarTimer = Timer(const Duration(seconds: 4), () {
      if (mounted && _toolbarAutoHide == true) {
        setState(() => _toolbarVisible = false);
      }
    });
  }

  void _toggleToolbarFromPage() {
    if (_toolbarAutoHide != true) return;
    if (_toolbarVisible) {
      _toolbarTimer?.cancel();
      setState(() => _toolbarVisible = false);
    } else {
      _showToolbarAndScheduleHide();
    }
  }

  void _scheduleKhatmaPage(int page) {
    _khatmaPageTimer?.cancel();
    _khatmaPageTimer = Timer(const Duration(seconds: 5), () async {
      if (!mounted || _currentPage.value != page) return;
      try {
        if (!await Khatma.isActive()) {
          // Keep checking while this page stays open so starting a khatma
          // elsewhere does not require navigating away and back.
          _scheduleKhatmaPage(page);
          return;
        }
        final recorded = await Khatma.recordPage(page);
        if (recorded) await _syncHomeWidget(page);
      } catch (error, stack) {
        debugPrint('Khatma page tracking failed: $error\n$stack');
      }
    });
  }

  Future<void> _syncHomeWidget(int page) async {
    await HomeWidgetSync.update(page);
  }
}

void _showPageAyat(BuildContext context, int page) {
  final rootContext = context;
  final verses = QuranRepository.instance.pages[page - 1].verses;
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: Theme.of(context).colorScheme.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
    ),
    builder: (sheetContext) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: .68,
      maxChildSize: .9,
      builder: (context, controller) => Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 0, 18, 12),
            child: Row(children: [
              Icon(Icons.auto_stories_rounded, color: AppColors.gold),
              SizedBox(width: 9),
              Text('آيات الصفحة',
                  style: TextStyle(
                      fontFamily: 'Amiri',
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).colorScheme.onSurface)),
            ]),
          ),
          Expanded(
            child: ListView.separated(
              controller: controller,
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
              itemCount: verses.length,
              separatorBuilder: (_, __) => Divider(
                  height: 1, color: AppColors.gold.withValues(alpha: .18)),
              itemBuilder: (context, i) {
                final verse = verses[i];
                final surah = QuranRepository.instance.surahs[verse.surah - 1];
                return ListTile(
                  contentPadding:
                      const EdgeInsets.symmetric(vertical: 5, horizontal: 8),
                  title: Text(verse.text,
                      textDirection: TextDirection.rtl,
                      textAlign: TextAlign.right,
                      style: TextStyle(
                          fontFamily: 'Amiri',
                          fontSize: 21,
                          height: 1.7,
                          color: Theme.of(context).colorScheme.onSurface)),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: 5),
                    child: Text('${surah.name} • الآية ${verse.ayah}',
                        style: TextStyle(
                            fontSize: 11,
                            color: Theme.of(context)
                                .colorScheme
                                .onSurfaceVariant)),
                  ),
                  trailing: IconButton.filledTonal(
                    tooltip: 'تشغيل الآية',
                    icon: const Icon(Icons.play_arrow_rounded),
                    onPressed: () {
                      Navigator.pop(sheetContext);
                      Navigator.of(rootContext).push(MaterialPageRoute(
                        builder: (_) => AudioScreen(
                          surahId: verse.surah,
                          page: page,
                          startAyah: verse.ayah,
                          initialMode: RangeMode.ayah,
                        ),
                      ));
                    },
                  ),
                  onTap: () => _showVerseActions(rootContext, verse, page),
                );
              },
            ),
          ),
        ],
      ),
    ),
  );
}

Future<void> _showVerseActions(
    BuildContext context, Verse verse, int page) async {
  final surah = QuranRepository.instance.surahs[verse.surah - 1];
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: Theme.of(context).colorScheme.surface,
    shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    builder: (sheetContext) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 22),
        child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(children: [
                const Icon(Icons.auto_awesome_rounded, color: AppColors.gold),
                const SizedBox(width: 8),
                Text('${surah.name} • الآية ${verse.ayah}',
                    style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).colorScheme.onSurface)),
              ]),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                    color:
                        Theme.of(context).colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                        color: AppColors.gold.withValues(alpha: .35))),
                child: Text(verse.text,
                    textDirection: TextDirection.rtl,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontFamily: 'Amiri',
                        fontSize: 25,
                        height: 1.8,
                        color: Theme.of(context).colorScheme.onSurface)),
              ),
              const SizedBox(height: 16),
              GridView.count(
                  crossAxisCount: 3,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: 1.22,
                  children: [
                    _VerseActionTile(
                        icon: Icons.play_circle_fill_rounded,
                        label: 'استماع',
                        onTap: () {
                          Navigator.pop(sheetContext);
                          Navigator.of(context).push(MaterialPageRoute(
                              builder: (_) => AudioScreen(
                                  surahId: verse.surah,
                                  page: page,
                                  startAyah: verse.ayah,
                                  initialMode: RangeMode.ayah)));
                        }),
                    _VerseActionTile(
                        icon: Icons.menu_book_rounded,
                        label: 'التفسير',
                        onTap: () {
                          Navigator.pop(sheetContext);
                          _showSingleTafsir(context, verse);
                        }),
                    _VerseActionTile(
                        icon: Icons.translate_rounded,
                        label: 'الترجمة',
                        onTap: () {
                          Navigator.pop(sheetContext);
                          _showVerseTranslation(context, verse);
                        }),
                    _VerseActionTile(
                        icon: Icons.content_copy_rounded,
                        label: 'نسخ',
                        onTap: () async {
                          await Clipboard.setData(ClipboardData(
                              text:
                                  '${verse.text}\n[${surah.name}: ${verse.ayah}]'));
                          if (sheetContext.mounted) Navigator.pop(sheetContext);
                          if (context.mounted)
                            ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('تم نسخ الآية')));
                        }),
                    _VerseActionTile(
                        icon: Icons.ios_share_rounded,
                        label: 'مشاركة',
                        onTap: () {
                          Navigator.pop(sheetContext);
                          Share.share(
                              '${verse.text}\n\nسورة ${surah.name} - الآية ${verse.ayah}');
                        }),
                    _VerseActionTile(
                        icon: Icons.bookmark_add_rounded,
                        label: 'حفظ الآية',
                        onTap: () async {
                          final prefs = await SharedPreferences.getInstance();
                          final items =
                              prefs.getStringList('saved_ayahs') ?? <String>[];
                          final value = '${verse.surah}:${verse.ayah}';
                          if (!items.contains(value)) items.add(value);
                          await prefs.setStringList('saved_ayahs', items);
                          if (sheetContext.mounted) Navigator.pop(sheetContext);
                          if (context.mounted)
                            ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                    content: Text('تم حفظ الآية في العلامات')));
                        }),
                  ]),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () {
                  Navigator.pop(sheetContext);
                  _showWordMeanings(context, verse);
                },
                icon: const Icon(Icons.spellcheck_rounded),
                label: const Text('معاني الكلمات'),
                style: OutlinedButton.styleFrom(
                    foregroundColor: Theme.of(context).colorScheme.primary,
                    side:
                        BorderSide(color: AppColors.gold.withValues(alpha: .6)),
                    padding: const EdgeInsets.symmetric(vertical: 12)),
              ),
            ]),
      ),
    ),
  );
}

void _showSingleTafsir(BuildContext context, Verse verse) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: Theme.of(context).colorScheme.surface,
    shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
    builder: (sheetContext) => FutureBuilder<Map<String, String>>(
      future: Tafsir.load(),
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done)
          return const SizedBox(
              height: 220, child: Center(child: CircularProgressIndicator()));
        if (snap.hasError)
          return const SizedBox(
              height: 180, child: Center(child: Text('تعذّر تحميل التفسير')));
        final body = snap.data?['${verse.surah}:${verse.ayah}'] ??
            'لا يتوفر تفسير لهذه الآية.';
        return Padding(
          padding: EdgeInsets.fromLTRB(
              20, 12, 20, 24 + MediaQuery.of(context).viewInsets.bottom),
          child: SingleChildScrollView(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                Text('التفسير الميسر',
                    style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).colorScheme.onSurface)),
                const SizedBox(height: 12),
                Text(verse.text,
                    textDirection: TextDirection.rtl,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontFamily: 'Amiri',
                        fontSize: 22,
                        height: 1.8,
                        color: Theme.of(context).colorScheme.onSurface)),
                const Divider(height: 28),
                Text(body,
                    textDirection: TextDirection.rtl,
                    textAlign: TextAlign.justify,
                    style: TextStyle(
                        fontSize: 16,
                        height: 1.9,
                        color: Theme.of(context).colorScheme.onSurface)),
              ])),
        );
      },
    ),
  );
}

void _showVerseTranslation(BuildContext context, Verse verse) {
  showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    backgroundColor: Theme.of(context).colorScheme.surface,
    shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
    builder: (sheetContext) => FutureBuilder<String>(
      future: _loadVerseTranslation(verse),
      builder: (context, snap) {
        Widget content;
        if (snap.connectionState != ConnectionState.done) {
          content = const SizedBox(
              height: 180, child: Center(child: CircularProgressIndicator()));
        } else if (snap.hasError) {
          content = const Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                  'تعذّر تحميل الترجمة. تحقق من اتصال الإنترنت وحاول مرة أخرى.',
                  textAlign: TextAlign.center));
        } else {
          content = Padding(
              padding: const EdgeInsets.all(20),
              child: Text(snap.data ?? '',
                  textDirection: TextDirection.ltr,
                  textAlign: TextAlign.left,
                  style: TextStyle(
                      fontSize: 17,
                      height: 1.8,
                      color: Theme.of(context).colorScheme.onSurface)));
        }
        return SafeArea(
            child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
              Padding(
                  padding: EdgeInsets.fromLTRB(20, 8, 20, 0),
                  child: Text('English translation • Sahih International',
                      textDirection: TextDirection.ltr,
                      style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 17,
                          color: Theme.of(context).colorScheme.onSurface))),
              const Divider(),
              content,
              const SizedBox(height: 12),
            ]));
      },
    ),
  );
}

Future<String> _loadVerseTranslation(Verse verse) async {
  final uri = Uri.https(
      'api.alquran.cloud', '/v1/ayah/${verse.surah}:${verse.ayah}/en.sahih');
  final response = await http.get(uri).timeout(const Duration(seconds: 15));
  if (response.statusCode != 200) throw Exception('Translation request failed');
  final json = jsonDecode(response.body) as Map<String, dynamic>;
  final data = json['data'] as Map<String, dynamic>?;
  final text = data?['text'] as String?;
  if (text == null || text.isEmpty) throw Exception('Translation is empty');
  return text;
}

void _showWordMeanings(BuildContext context, Verse verse) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: Theme.of(context).colorScheme.surface,
    builder: (sheetContext) => SizedBox(
      height: MediaQuery.sizeOf(sheetContext).height * .78,
      child: FutureBuilder<List<WordMeaningBook>>(
        future: WordMeanings.load(verse.surah, verse.ayah),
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
                    const Icon(Icons.wifi_off_rounded, size: 40),
                    const SizedBox(height: 12),
                    Text(
                      SettingsScope.of(context).isEnglish
                          ? 'Word meanings need an internet connection.'
                          : 'معاني الكلمات تحتاج اتصالًا بالإنترنت.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.check),
                      label: Text(context.tr('done')),
                    ),
                  ],
                ),
              ),
            );
          }
          final books = snapshot.data ?? const <WordMeaningBook>[];
          if (books.isEmpty) {
            return const Center(
                child: Text('لا تتوفر معاني لهذه الآية حاليًا.'));
          }
          final surah = QuranRepository.instance.surahs[verse.surah - 1];
          return ListView(
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
            children: [
              Text(
                'معاني كلمات ${surah.name} • الآية ${verse.ayah}',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              Text(
                'تفسير غريب القرآن • الموسوعة القرآنية',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 14),
              for (final book in books)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(book.title,
                            style: Theme.of(context).textTheme.titleMedium),
                        if (book.author.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(book.author,
                              style: Theme.of(context).textTheme.bodySmall),
                        ],
                        const Divider(height: 20),
                        for (final word in book.words)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text(
                                  word.text,
                                  textDirection: TextDirection.rtl,
                                  style: TextStyle(
                                    fontFamily: 'Amiri',
                                    fontSize: 21,
                                    color:
                                        Theme.of(context).colorScheme.primary,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  word.meaning,
                                  textDirection: TextDirection.rtl,
                                  style: Theme.of(context).textTheme.bodyMedium,
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    ),
  );
}

class _VerseActionTile extends StatelessWidget {
  const _VerseActionTile(
      {required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Material(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Container(
            decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border:
                    Border.all(color: AppColors.gold.withValues(alpha: .3))),
            child:
                Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(icon,
                  color: Theme.of(context).colorScheme.onSurface, size: 25),
              const SizedBox(height: 6),
              Text(label,
                  style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Theme.of(context).colorScheme.onSurface)),
            ]),
          ),
        ),
      );
}

/// A tap target for each contiguous glyph run in a Mushaf line.
/// It keeps the original QCF glyph font and line layout intact.
class _InteractiveGlyphLine extends StatefulWidget {
  const _InteractiveGlyphLine({
    required this.text,
    required this.fontFamily,
    required this.fontSize,
    required this.lineStart,
    required this.totalLayoutGlyphs,
    required this.verseGlyphLengths,
    required this.verses,
    required this.onVerseTap,
    required this.selectedVerseKey,
    required this.textColor,
  });

  final String? selectedVerseKey;
  final Color textColor;
  final String text;
  final String fontFamily;
  final double fontSize;
  final int lineStart;
  final int totalLayoutGlyphs;
  final List<int> verseGlyphLengths;
  final List<Verse> verses;
  final ValueChanged<Verse> onVerseTap;

  @override
  State<_InteractiveGlyphLine> createState() => _InteractiveGlyphLineState();
}

class _InteractiveGlyphLineState extends State<_InteractiveGlyphLine> {
  final List<TapGestureRecognizer> _recognizers = [];

  @override
  void dispose() {
    for (final recognizer in _recognizers) {
      recognizer.dispose();
    }
    super.dispose();
  }

  int _verseIndexAt(int layoutPosition) {
    if (widget.verses.isEmpty) return 0;
    final totalVerseGlyphs =
        widget.verseGlyphLengths.fold<int>(0, (a, b) => a + b);
    if (totalVerseGlyphs == 0 || widget.totalLayoutGlyphs == 0) return 0;
    final aligned =
        ((layoutPosition / widget.totalLayoutGlyphs) * totalVerseGlyphs)
            .floor();
    var cursor = 0;
    for (var i = 0;
        i < widget.verseGlyphLengths.length && i < widget.verses.length;
        i++) {
      cursor += widget.verseGlyphLengths[i];
      if (aligned < cursor) return i;
    }
    return widget.verses.length - 1;
  }

  @override
  Widget build(BuildContext context) {
    final spans = <InlineSpan>[];
    var position = widget.lineStart;
    var recognizerIndex = 0;
    final tokens = widget.text.split(' ');
    for (var i = 0; i < tokens.length; i++) {
      final token = tokens[i];
      if (token.isEmpty) continue;
      final tokenLength = token.runes.length;
      final verseIndex = _verseIndexAt(position + (tokenLength ~/ 2));
      if (recognizerIndex >= _recognizers.length) {
        _recognizers.add(TapGestureRecognizer());
      }
      final recognizer = _recognizers[recognizerIndex++]
        ..onTap = () => widget.onVerseTap(widget.verses[verseIndex]);
      final verse = widget.verses[verseIndex];
      final selected =
          widget.selectedVerseKey == '${verse.surah}:${verse.ayah}';
      spans.add(TextSpan(
        text: token,
        recognizer: recognizer,
        style: TextStyle(
          color: selected ? const Color(0xFFD8B76A) : widget.textColor,
          backgroundColor: selected ? const Color(0x55D8B76A) : null,
          decoration: selected ? TextDecoration.underline : TextDecoration.none,
          decorationColor: AppColors.gold,
          decorationThickness: selected ? 2 : 1,
        ),
      ));
      position += tokenLength;
      if (i < tokens.length - 1) spans.add(const TextSpan(text: ' '));
    }

    return Text.rich(
      TextSpan(children: spans),
      textDirection: TextDirection.rtl,
      textAlign: TextAlign.center,
      maxLines: 1,
      style: TextStyle(
        fontFamily: widget.fontFamily,
        fontSize: widget.fontSize,
        height: 1.0,
        color: widget.textColor,
      ),
    );
  }
}

class _BarButton extends StatelessWidget {
  const _BarButton(
      {required this.icon, required this.label, required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: Theme.of(context).colorScheme.primary),
            Text(label,
                style: TextStyle(
                    fontSize: 11,
                    color: Theme.of(context).colorScheme.onSurfaceVariant)),
          ],
        ),
      ),
    );
  }
}

class _MushafTextPageView extends StatelessWidget {
  const _MushafTextPageView({
    required this.page,
    required this.fontSize,
    required this.pageColor,
    required this.onVerseTap,
  });

  final MushafPage page;
  final double fontSize;
  final MushafPageColor pageColor;
  final ValueChanged<Verse> onVerseTap;

  @override
  Widget build(BuildContext context) {
    final darkPaper = pageColor == MushafPageColor.black ||
        pageColor == MushafPageColor.charcoal;
    final textColor = darkPaper ? AppColors.textLight : AppColors.textDark;
    return Stack(
      children: [
        Positioned.fill(
            child: ColoredBox(color: _mushafPageBackground(pageColor))),
        if (pageColor == MushafPageColor.texturedPaper)
          const Positioned.fill(
              child: CustomPaint(painter: _PaperTexturePainter())),
        ListView.builder(
          key: PageStorageKey<int>(page.number),
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 84),
          itemCount: page.verses.length,
          itemBuilder: (context, index) {
            final verse = page.verses[index];
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Material(
                color: Theme.of(context).brightness == Brightness.dark &&
                        !darkPaper
                    ? Colors.white.withValues(alpha: .54)
                    : (darkPaper
                        ? Colors.white.withValues(alpha: .045)
                        : Colors.black.withValues(alpha: .035)),
                borderRadius: BorderRadius.circular(16),
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () => onVerseTap(verse),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 13),
                    child: Text(
                      '${verse.text}  ۞${verse.ayah}',
                      textDirection: TextDirection.rtl,
                      textAlign: TextAlign.justify,
                      style: TextStyle(
                        fontFamily: 'Amiri',
                        fontSize: fontSize,
                        height: 1.8,
                        color: textColor,
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}

Color _mushafPageBackground(MushafPageColor color) {
  switch (color) {
    case MushafPageColor.warm:
      return const Color(0xFFFFF8E8);
    case MushafPageColor.white:
      return Colors.white;
    case MushafPageColor.black:
      return Colors.black;
    case MushafPageColor.ivoryPaper:
      return const Color(0xFFFFFCF4);
    case MushafPageColor.texturedPaper:
      return const Color(0xFFF2E6CF);
    case MushafPageColor.charcoal:
      return const Color(0xFF17151B);
  }
}

class _PaperTexturePainter extends CustomPainter {
  const _PaperTexturePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF90764A).withValues(alpha: .09);
    for (var y = 17.0; y < size.height; y += 41) {
      for (var x = ((y ~/ 41).isEven ? 13.0 : 31.0); x < size.width; x += 47) {
        canvas.drawCircle(Offset(x, y), 0.8, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _PaperTexturePainter oldDelegate) => false;
}

class _MushafPageView extends StatefulWidget {
  // Keep only a small window of rendered page data. PageView keeps nearby pages
  // alive; this also lets a page that is revisited paint immediately.
  static final Map<int, List<Object?>> _readyPages = {};
  static final Map<int, Future<List<Object?>>> _pageLoads = {};

  static List<Object?>? _cachedPage(int page) {
    final value = _readyPages.remove(page);
    if (value != null) _readyPages[page] = value;
    return value;
  }

  static Future<List<Object?>> _loadPage(int page) =>
      _pageLoads.putIfAbsent(page, () {
        final future = Future.wait<Object?>(
            [MushafFonts.ensure(page), MushafLayout.load()]);
        return future.then((value) {
          _readyPages.remove(page);
          _readyPages[page] = value;
          while (_readyPages.length > 5) {
            _readyPages.remove(_readyPages.keys.first);
          }
          _pageLoads.remove(page);
          return value;
        }, onError: (Object error, StackTrace stack) {
          _pageLoads.remove(page);
          Error.throwWithStackTrace(error, stack);
        });
      });
  const _MushafPageView(
      {required this.page,
      required this.fontSize,
      required this.pageColor,
      required this.onVerseTap,
      required this.selectedVerseKey});

  final MushafPage page;
  final double fontSize;
  final MushafPageColor pageColor;
  final ValueChanged<Verse> onVerseTap;
  final String? selectedVerseKey;

  @override
  State<_MushafPageView> createState() => _MushafPageViewState();
}

class _MushafPageViewState extends State<_MushafPageView> {
  final TransformationController _transform = TransformationController();

  double get _scale => (widget.fontSize / AppSettings.defaultFontSize)
      .clamp(0.72, 1.82)
      .toDouble();

  void _applyScale() {
    final scale = _scale;
    _transform.value = Matrix4.identity()..scale(scale);
  }

  @override
  void initState() {
    super.initState();
    _applyScale();
  }

  @override
  void didUpdateWidget(covariant _MushafPageView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.fontSize != widget.fontSize ||
        oldWidget.page.number != widget.page.number) {
      _applyScale();
    }
  }

  @override
  void dispose() {
    _transform.dispose();
    super.dispose();
  }

  // Frame artwork (hafs-adi page-frame), viewBox 64.419 x 100.
  // Text area inside the frame (the asset's own text-area slot).
  static const Rect _textSlot = Rect.fromLTWH(
      4.2763 / 64.419, 5.0439 / 100, 55.8662 / 64.419, 89.9671 / 100);
  // Surah name box inside the header artwork (hafs-adi surah-header, viewBox 872.674 x 100).
  static const double _headerAspect = 872.674 / 100;
  static const Rect _nameSlot = Rect.fromLTWH(
      239.8256 / 872.674, 9.593 / 100, 393.314 / 872.674, 81.1047 / 100);

  static const String _frameAsset =
      'assets/ornaments/page-frames__mushaf-hafs-adi.svg';
  static const String _headerAsset =
      'assets/ornaments/surah-headers__mushaf-hafs-adi.svg';
  static const String _basmala = 'بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ';

  // Base glyph size; scaled by the font-size setting (default 22).
  static const double _glyphBase = 48;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Object?>>(
      future: _MushafPageView._loadPage(widget.page.number),
      initialData: _MushafPageView._cachedPage(widget.page.number),
      builder: (context, snap) {
        if (snap.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                'تعذّر تحميل صفحة ${widget.page.number}. تأكد إن ملفات الخطوط موجودة في assets/fonts/mushaf_v2.',
                textAlign: TextAlign.center,
                style:
                    TextStyle(color: Theme.of(context).colorScheme.onSurface),
              ),
            ),
          );
        }
        if (snap.data == null) {
          return const Center(child: CircularProgressIndicator());
        }

        final layout = snap.data![1] as MushafLayout;
        final lines = layout.linesFor(widget.page.number);
        return InteractiveViewer(
          transformationController: _transform,
          constrained: true,
          panEnabled: _scale > 1,
          panAxis: PanAxis.free,
          alignment: Alignment.center,
          scaleEnabled: false,
          minScale: 0.72,
          maxScale: 1.82,
          boundaryMargin: const EdgeInsets.all(120),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
            child: LayoutBuilder(
              builder: (context, constraints) => _buildPage(
                context,
                lines,
                constraints.biggest,
                widget.pageColor,
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildPage(BuildContext context, List<LayoutLine> lines, Size size,
      MushafPageColor pageColor) {
    final w = size.width;
    final h = size.height;
    final slot = Rect.fromLTWH(_textSlot.left * w, _textSlot.top * h,
        _textSlot.width * w, _textSlot.height * h);
    final byNumber = {for (final l in lines) l.number: l};
    // Build a sequential hit map from the page's verse glyph strings to the rendered lines.
    // The two bundled QCF datasets use different private-use glyph codepoints, so positions
    // are aligned proportionally while preserving the exact verse order and boundaries.
    final verseGlyphLengths = widget.page.glyphs
        .split(' ')
        .where((value) => value.isNotEmpty)
        .map((value) => value.runes.length)
        .toList();
    final lineStarts = <int, int>{};
    var totalLayoutGlyphs = 0;
    for (var n = 1; n <= rowsFor(lines); n++) {
      final line = byNumber[n];
      if (line?.type == 'a') {
        lineStarts[n] = totalLayoutGlyphs;
        totalLayoutGlyphs += line!.text.replaceAll(' ', '').runes.length;
      }
    }

    return Stack(
      children: [
        Positioned.fill(
            child: ColoredBox(color: _pageBackground(context, pageColor))),
        Positioned.fill(
          child: ColorFiltered(
            colorFilter: Theme.of(context).brightness == Brightness.dark
                ? const ColorFilter.mode(Color(0xFFEDE5D3), BlendMode.modulate)
                : const ColorFilter.mode(Colors.white, BlendMode.modulate),
            child: SvgPicture.asset(_frameAsset, fit: BoxFit.fill),
          ),
        ),
        Positioned.fromRect(
          rect: slot,
          child: Column(
            children: [
              for (var n = 1; n <= rowsFor(lines); n++)
                Expanded(
                    child: _lineWidget(
                  context,
                  byNumber[n],
                  slot.width,
                  lineStart: lineStarts[n] ?? 0,
                  totalLayoutGlyphs: totalLayoutGlyphs,
                  verseGlyphLengths: verseGlyphLengths,
                  pageColor: pageColor,
                  selectedVerseKey: widget.selectedVerseKey,
                )),
            ],
          ),
        ),
      ],
    );
  }

  Color _pageBackground(BuildContext context, MushafPageColor color) {
    return _mushafPageBackground(color);
  }

  int rowsFor(List<LayoutLine> lines) => lines.isEmpty
      ? _linesPerPage
      : lines.fold<int>(1, (m, l) => l.number > m ? l.number : m);

  Widget _lineWidget(
    BuildContext context,
    LayoutLine? line,
    double slotWidth, {
    required int lineStart,
    required int totalLayoutGlyphs,
    required List<int> verseGlyphLengths,
    required MushafPageColor pageColor,
    required String? selectedVerseKey,
  }) {
    if (line == null) return const SizedBox.shrink();
    switch (line.type) {
      case 'a':
        return Center(
          child: FittedBox(
            // Pages 1 and 2 scale up to fill the page width; other pages only shrink to fit.
            fit: widget.page.number <= 2 ? BoxFit.contain : BoxFit.scaleDown,
            child: _InteractiveGlyphLine(
              text: line.text,
              fontFamily: MushafFonts.familyFor(widget.page.number),
              fontSize: _glyphBase,
              lineStart: lineStart,
              totalLayoutGlyphs: totalLayoutGlyphs,
              verseGlyphLengths: verseGlyphLengths,
              verses: widget.page.verses,
              onVerseTap: widget.onVerseTap,
              selectedVerseKey: widget.selectedVerseKey,
              textColor: pageColor == MushafPageColor.black ||
                      pageColor == MushafPageColor.charcoal
                  ? AppColors.textLight
                  : Colors.black,
            ),
          ),
        );
      case 'b':
        return Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              _basmala,
              textDirection: TextDirection.rtl,
              style: TextStyle(
                  fontFamily: 'Amiri',
                  fontSize: 21,
                  height: 1.0,
                  color: pageColor == MushafPageColor.black ||
                          pageColor == MushafPageColor.charcoal
                      ? AppColors.textLight
                      : Colors.black),
            ),
          ),
        );
      case 's':
        return _surahHeader(context, line.surah ?? 1, slotWidth, pageColor);
      default:
        return const SizedBox.shrink();
    }
  }

  Widget _surahHeader(BuildContext context, int surahNumber, double slotWidth,
      MushafPageColor pageColor) {
    final name = QuranRepository.instance.surahs[surahNumber - 1].name;
    final width = slotWidth * 0.9;
    final cx = _nameSlot.left + _nameSlot.width / 2;
    final cy = _nameSlot.top + _nameSlot.height / 2;

    return Center(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: SizedBox(
          width: width,
          child: AspectRatio(
            aspectRatio: _headerAspect,
            child: Stack(
              fit: StackFit.expand,
              children: [
                ColorFiltered(
                  colorFilter: Theme.of(context).brightness == Brightness.dark
                      ? const ColorFilter.mode(
                          Color(0xFFEDE5D3), BlendMode.modulate)
                      : const ColorFilter.mode(
                          Colors.white, BlendMode.modulate),
                  child: SvgPicture.asset(_headerAsset, fit: BoxFit.fill),
                ),
                Align(
                  alignment: Alignment(cx * 2 - 1, cy * 2 - 1),
                  child: FractionallySizedBox(
                    widthFactor: _nameSlot.width,
                    heightFactor: _nameSlot.height,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        'سورة $name',
                        textDirection: TextDirection.rtl,
                        style: TextStyle(
                            fontFamily: 'Amiri',
                            fontSize: 40,
                            fontWeight: FontWeight.bold,
                            color: pageColor == MushafPageColor.black ||
                                    pageColor == MushafPageColor.charcoal
                                ? AppColors.textLight
                                : Colors.black),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
