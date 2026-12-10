import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../app_settings.dart';
import '../data/activity.dart';

enum _ActivityRange { week, month, year }

enum _ActivityMetric { pages, khatma, listening, azkar, tasbeeh }

class ActivityScreen extends StatefulWidget {
  const ActivityScreen({super.key});

  @override
  State<ActivityScreen> createState() => _ActivityScreenState();
}

class _ActivityScreenState extends State<ActivityScreen> {
  late Future<Map<String, Map<String, int>>> _activity;
  _ActivityRange _range = _ActivityRange.week;
  _ActivityMetric _metric = _ActivityMetric.pages;
  int? _selectedPoint;

  @override
  void initState() {
    super.initState();
    _activity = Activity.load();
  }

  Future<void> _refresh() async {
    final refresh = Activity.load();
    setState(() => _activity = refresh);
    await refresh;
  }

  @override
  Widget build(BuildContext context) {
    final settings = SettingsScope.of(context);
    final english = settings.isEnglish;

    return Scaffold(
      appBar: AppBar(
        title: Text(english ? 'My activity' : 'نشاطي'),
        actions: [
          IconButton(
            tooltip: english ? 'Refresh activity' : 'تحديث النشاط',
            onPressed: _refresh,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: FutureBuilder<Map<String, Map<String, int>>>(
        future: _activity,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Text(english
                  ? 'Could not load activity.'
                  : 'تعذّر تحميل سجل النشاط.'),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final log = snapshot.data!;
          final today = log[Activity.dayKey()] ?? const <String, int>{};
          final totals = <String, int>{};
          for (final day in log.values) {
            day.forEach(
                (key, value) => totals[key] = (totals[key] ?? 0) + value);
          }
          final points = _points(log, _range, _metric, DateTime.now(), english);
          final periodTotal =
              points.fold<int>(0, (sum, point) => sum + point.value);
          final average =
              points.isEmpty ? 0 : (periodTotal / points.length).round();
          final colors = Theme.of(context).colorScheme;

          return RefreshIndicator(
            onRefresh: () async => _refresh(),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
              children: [
                _todayCard(context, today, settings.wirdStreak, english),
                const SizedBox(height: 22),
                _sectionTitle(context, english ? 'Today' : 'ملخص اليوم'),
                _statsGrid(context, today, english),
                const SizedBox(height: 22),
                _chartCard(
                  context,
                  points: points,
                  range: _range,
                  metric: _metric,
                  english: english,
                  total: periodTotal,
                  average: average,
                  selectedPoint: _selectedPoint,
                  onPointSelected: (value) =>
                      setState(() => _selectedPoint = value),
                  onRangeChanged: (value) => setState(() {
                    _range = value;
                    _selectedPoint = null;
                  }),
                  onMetricChanged: (value) => setState(() {
                    _metric = value;
                    _selectedPoint = null;
                  }),
                ),
                const SizedBox(height: 22),
                _sectionTitle(
                    context, english ? 'All time' : 'منذ استخدام التطبيق'),
                _statsGrid(context, totals, english),
                const SizedBox(height: 18),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    color:
                        colors.surfaceContainerHighest.withValues(alpha: .55),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.lock_outline_rounded,
                          size: 18, color: colors.onSurfaceVariant),
                      const SizedBox(width: 9),
                      Expanded(
                        child: Text(
                          english
                              ? 'Your activity is stored on this device.'
                              : 'يُحفظ سجل نشاطك على هذا الجهاز.',
                          style: TextStyle(
                              color: colors.onSurfaceVariant, fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _todayCard(
      BuildContext context, Map<String, int> today, int streak, bool english) {
    final colors = Theme.of(context).colorScheme;
    final pages = today['pages'] ?? 0;
    final minutes = (today['seconds'] ?? 0) ~/ 60;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: Theme.of(context).brightness == Brightness.dark
              ? const [Color(0xFF201B14), Color(0xFF121114)]
              : const [Color(0xFF211333), Color(0xFF43265F)],
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: colors.primary.withValues(alpha: .42)),
      ),
      child: Row(
        children: [
          Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: .12),
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Icon(Icons.auto_stories_rounded,
                color: Color(0xFFE8D6A5), size: 29),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(english ? 'Today’s journey' : 'رحلتك اليوم',
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Text(
                  english
                      ? '$pages pages · $minutes min listening'
                      : '$pages صفحة · $minutes دقيقة استماع',
                  style: TextStyle(
                      color: Colors.white.withValues(alpha: .78), fontSize: 12),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            children: [
              const Icon(Icons.local_fire_department_rounded,
                  color: Color(0xFFE8D6A5), size: 23),
              Text('$streak',
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 19,
                      fontWeight: FontWeight.bold)),
              Text(english ? 'streak' : 'متتابع',
                  style: TextStyle(
                      color: Colors.white.withValues(alpha: .78),
                      fontSize: 10)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(BuildContext context, String title) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Text(title,
            style: TextStyle(
                color: Theme.of(context).colorScheme.onSurface,
                fontWeight: FontWeight.bold,
                fontSize: 17)),
      );

  Widget _statsGrid(
      BuildContext context, Map<String, int> values, bool english) {
    final stats = <_StatItem>[
      _StatItem(Icons.menu_book_rounded, '${values['pages'] ?? 0}',
          english ? 'Pages read' : 'صفحة مقروءة'),
      _StatItem(Icons.auto_stories_rounded, '${values['khatma_pages'] ?? 0}',
          english ? 'Khatma pages' : 'صفحات الختمة'),
      _StatItem(Icons.headphones_rounded, '${(values['seconds'] ?? 0) ~/ 60}',
          english ? 'Minutes listened' : 'دقيقة استماع'),
      _StatItem(Icons.favorite_rounded, '${values['azkar'] ?? 0}',
          english ? 'Azkar recited' : 'ذكر مقروء'),
      _StatItem(Icons.toll_rounded, '${values['tasbeeh'] ?? 0}',
          english ? 'Tasbeeh counts' : 'تسبيحة'),
    ];
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: stats.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: 1.7,
      ),
      itemBuilder: (context, index) => _statCard(context, stats[index]),
    );
  }

  Widget _statCard(BuildContext context, _StatItem stat) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: colors.primary.withValues(alpha: .22)),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: colors.primary.withValues(alpha: .12),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(stat.icon, color: colors.primary, size: 21),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(stat.value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        color: colors.onSurface,
                        fontSize: 20,
                        fontWeight: FontWeight.bold)),
                const SizedBox(height: 2),
                Text(stat.label,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        color: colors.onSurfaceVariant, fontSize: 11)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _chartCard(
    BuildContext context, {
    required List<_ChartPoint> points,
    required _ActivityRange range,
    required _ActivityMetric metric,
    required bool english,
    required int total,
    required int average,
    required int? selectedPoint,
    required ValueChanged<int> onPointSelected,
    required ValueChanged<_ActivityRange> onRangeChanged,
    required ValueChanged<_ActivityMetric> onMetricChanged,
  }) {
    final colors = Theme.of(context).colorScheme;
    final rangeLabels = <_ActivityRange, String>{
      _ActivityRange.week: english ? 'Week' : 'أسبوعي',
      _ActivityRange.month: english ? 'Month' : 'شهري',
      _ActivityRange.year: english ? 'Year' : 'سنوي',
    };
    final metricLabels = <_ActivityMetric, String>{
      _ActivityMetric.pages: english ? 'Pages' : 'القراءة',
      _ActivityMetric.khatma: english ? 'Khatma' : 'الختمة',
      _ActivityMetric.listening: english ? 'Listening' : 'الاستماع',
      _ActivityMetric.azkar: english ? 'Azkar' : 'الأذكار',
      _ActivityMetric.tasbeeh: english ? 'Tasbeeh' : 'التسبيح',
    };
    final unit = _unit(metric, english);
    final maxValue = points.fold<int>(
        0, (max, point) => point.value > max ? point.value : max);
    final rangeDescription = switch (range) {
      _ActivityRange.week => english ? 'Last 7 days' : 'آخر 7 أيام',
      _ActivityRange.month =>
        english ? 'This month so far' : 'هذا الشهر حتى اليوم',
      _ActivityRange.year =>
        english ? 'This year so far' : 'هذا العام حتى الآن',
    };
    final averageUnit = range == _ActivityRange.year
        ? (english ? 'month' : 'شهر')
        : (english ? 'day' : 'يوم');
    final activeIndex = (selectedPoint ?? points.length - 1)
        .clamp(0, points.length - 1)
        .toInt();
    final activePoint = points[activeIndex];

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: colors.primary.withValues(alpha: .24)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(english ? 'Activity chart' : 'مخطط النشاط',
                    style: TextStyle(
                        color: colors.onSurface,
                        fontSize: 17,
                        fontWeight: FontWeight.bold)),
              ),
              Text(rangeDescription,
                  style:
                      TextStyle(color: colors.onSurfaceVariant, fontSize: 11)),
            ],
          ),
          const SizedBox(height: 14),
          SegmentedButton<_ActivityRange>(
            showSelectedIcon: false,
            segments: [
              for (final item in _ActivityRange.values)
                ButtonSegment(value: item, label: Text(rangeLabels[item]!)),
            ],
            selected: {range},
            onSelectionChanged: (value) => onRangeChanged(value.first),
          ),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final item in _ActivityMetric.values) ...[
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 7),
                    child: ChoiceChip(
                      label: Text(metricLabels[item]!),
                      selected: metric == item,
                      onSelected: (_) => onMetricChanged(item),
                      visualDensity: VisualDensity.compact,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Text(
                  english ? 'Total: $total $unit' : 'الإجمالي: $total $unit',
                  style: TextStyle(
                      color: colors.onSurface,
                      fontSize: 14,
                      fontWeight: FontWeight.bold),
                ),
              ),
              Text(
                english
                    ? 'Avg. $average / $averageUnit'
                    : 'المتوسط $average لكل $averageUnit',
                style: TextStyle(color: colors.onSurfaceVariant, fontSize: 10),
              ),
            ],
          ),
          const SizedBox(height: 8),
          LayoutBuilder(
            builder: (context, constraints) {
              final width = range == _ActivityRange.month
                  ? math
                      .max(constraints.maxWidth, points.length * 27.0)
                      .toDouble()
                  : constraints.maxWidth;
              return SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: SizedBox(
                  width: width,
                  height: 190,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTapUp: (details) {
                      final plotWidth = width - 16;
                      if (plotWidth <= 0) return;
                      final index = ((details.localPosition.dx - 8) /
                              plotWidth *
                              points.length)
                          .floor()
                          .clamp(0, points.length - 1)
                          .toInt();
                      onPointSelected(index);
                    },
                    child: CustomPaint(
                      painter: _ActivityChartPainter(
                        points: points,
                        maxValue: maxValue,
                        dense: range == _ActivityRange.month,
                        primary: colors.primary,
                        selectedColor: colors.secondary,
                        selectedIndex: activeIndex,
                        grid: colors.outlineVariant.withValues(alpha: .35),
                        label: colors.onSurfaceVariant,
                        direction: Directionality.of(context),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: colors.primary.withValues(alpha: .08),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Row(
              children: [
                Icon(Icons.touch_app_rounded, size: 17, color: colors.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${english ? 'Selected' : 'المحدد'}: ${activePoint.detailLabel ?? activePoint.label}',
                    style:
                        TextStyle(color: colors.onSurfaceVariant, fontSize: 12),
                  ),
                ),
                Text(
                  '${activePoint.value} $unit',
                  style: TextStyle(
                      color: colors.onSurface,
                      fontWeight: FontWeight.bold,
                      fontSize: 13),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

List<_ChartPoint> _points(
  Map<String, Map<String, int>> log,
  _ActivityRange range,
  _ActivityMetric metric,
  DateTime now,
  bool english,
) {
  final currentDay = DateTime(now.year, now.month, now.day);
  if (range == _ActivityRange.week) {
    return [
      for (var offset = 6; offset >= 0; offset--)
        _weekPoint(log, currentDay, offset, metric, english),
    ];
  }

  if (range == _ActivityRange.month) {
    final first = DateTime(now.year, now.month, 1);
    return [
      for (var day = 0; day < now.day; day++)
        _monthPoint(log, first.add(Duration(days: day)), metric, english),
    ];
  }

  return [
    for (var month = 1; month <= now.month; month++)
      _yearPoint(log, now.year, month, metric, english),
  ];
}

_ChartPoint _monthPoint(
  Map<String, Map<String, int>> log,
  DateTime date,
  _ActivityMetric metric,
  bool english,
) =>
    _ChartPoint(
      '${date.day}',
      _valueForDay(log, date, metric),
      detailLabel: english
          ? '${_monthLabel(date.month, true)} ${date.day}, ${date.year}'
          : '${date.day} ${_monthLabel(date.month, false)} ${date.year}',
    );

_ChartPoint _yearPoint(
  Map<String, Map<String, int>> log,
  int year,
  int month,
  _ActivityMetric metric,
  bool english,
) =>
    _ChartPoint(
      _monthLabel(month, english),
      _valueForMonth(log, year, month, metric),
      detailLabel: '${_monthLabel(month, english)} $year',
    );

_ChartPoint _weekPoint(
  Map<String, Map<String, int>> log,
  DateTime today,
  int offset,
  _ActivityMetric metric,
  bool english,
) {
  final date = DateTime(today.year, today.month, today.day - offset);
  return _ChartPoint(
    _weekdayLabel(date, english),
    _valueForDay(log, date, metric),
    detailLabel: english
        ? '${_weekdayLabel(date, true)} ${date.day}/${date.month}/${date.year}'
        : '${date.day}/${date.month}/${date.year} ${_weekdayLabel(date, false)}',
  );
}

int _valueForDay(
    Map<String, Map<String, int>> log, DateTime day, _ActivityMetric metric) {
  final values = log[Activity.dayKey(day)];
  return _displayValue(values, metric);
}

int _valueForMonth(Map<String, Map<String, int>> log, int year, int month,
    _ActivityMetric metric) {
  var total = 0;
  for (final entry in log.entries) {
    final date = DateTime.tryParse(entry.key);
    if (date != null && date.year == year && date.month == month) {
      total += entry.value[_metricKey(metric)] ?? 0;
    }
  }
  return metric == _ActivityMetric.listening ? total ~/ 60 : total;
}

int _displayValue(Map<String, int>? values, _ActivityMetric metric) {
  final value = values?[_metricKey(metric)] ?? 0;
  return metric == _ActivityMetric.listening ? value ~/ 60 : value;
}

String _metricKey(_ActivityMetric metric) => switch (metric) {
      _ActivityMetric.pages => 'pages',
      _ActivityMetric.khatma => 'khatma_pages',
      _ActivityMetric.listening => 'seconds',
      _ActivityMetric.azkar => 'azkar',
      _ActivityMetric.tasbeeh => 'tasbeeh',
    };

String _unit(_ActivityMetric metric, bool english) => switch (metric) {
      _ActivityMetric.pages => english ? 'pages' : 'صفحة',
      _ActivityMetric.khatma => english ? 'pages' : 'صفحة',
      _ActivityMetric.listening => english ? 'minutes' : 'دقيقة',
      _ActivityMetric.azkar => english ? 'azkar' : 'ذكر',
      _ActivityMetric.tasbeeh => english ? 'counts' : 'تسبيحة',
    };

String _weekdayLabel(DateTime date, bool english) {
  const en = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  const ar = ['إث', 'ثل', 'أر', 'خم', 'جم', 'سب', 'أح'];
  return (english ? en : ar)[date.weekday - 1];
}

String _monthLabel(int month, bool english) {
  const en = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  const ar = [
    'ينا',
    'فبر',
    'مار',
    'أبر',
    'ماي',
    'يون',
    'يول',
    'أغس',
    'سبت',
    'أكت',
    'نوف',
    'ديس',
  ];
  return (english ? en : ar)[month - 1];
}

class _ActivityChartPainter extends CustomPainter {
  const _ActivityChartPainter({
    required this.points,
    required this.maxValue,
    required this.dense,
    required this.primary,
    required this.selectedColor,
    required this.selectedIndex,
    required this.grid,
    required this.label,
    required this.direction,
  });

  final List<_ChartPoint> points;
  final int maxValue;
  final bool dense;
  final Color primary;
  final Color selectedColor;
  final int selectedIndex;
  final Color grid;
  final Color label;
  final TextDirection direction;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) return;
    const left = 8.0;
    const right = 8.0;
    const top = 12.0;
    const bottom = 31.0;
    final chartHeight = size.height - top - bottom;
    final chartWidth = size.width - left - right;
    final baseline = top + chartHeight;
    final gridPaint = Paint()
      ..color = grid
      ..strokeWidth = 1;

    for (var line = 0; line <= 3; line++) {
      final y = top + chartHeight * line / 3;
      canvas.drawLine(
          Offset(left, y), Offset(size.width - right, y), gridPaint);
    }

    final slot = chartWidth / points.length;
    final barWidth = math.min(24.0, slot * (dense ? .55 : .58));
    final topLabelIndices = dense
        ? <int>{
            0,
            for (var i = 4; i < points.length; i += 5) i,
            points.length - 1
          }
        : <int>{for (var i = 0; i < points.length; i++) i};
    final safeMax = maxValue == 0 ? 1 : maxValue;

    for (var i = 0; i < points.length; i++) {
      final point = points[i];
      final centerX = left + slot * (i + .5);
      final height = point.value == 0
          ? 0.0
          : math.max(3.0, chartHeight * point.value / safeMax);
      if (height > 0) {
        final rect = RRect.fromRectAndRadius(
          Rect.fromLTWH(
              centerX - barWidth / 2, baseline - height, barWidth, height),
          const Radius.circular(6),
        );
        canvas.drawRRect(rect,
            Paint()..color = i == selectedIndex ? selectedColor : primary);
      }

      if (topLabelIndices.contains(i)) {
        final text = TextPainter(
          text: TextSpan(
            text: point.label,
            style: TextStyle(color: label, fontSize: dense ? 9 : 10),
          ),
          textDirection: direction,
          maxLines: 1,
        )..layout(maxWidth: slot + 6);
        text.paint(canvas, Offset(centerX - text.width / 2, baseline + 8));
      }
    }
  }

  @override
  bool shouldRepaint(covariant _ActivityChartPainter oldDelegate) =>
      oldDelegate.points != points ||
      oldDelegate.maxValue != maxValue ||
      oldDelegate.dense != dense ||
      oldDelegate.primary != primary ||
      oldDelegate.selectedColor != selectedColor ||
      oldDelegate.selectedIndex != selectedIndex ||
      oldDelegate.grid != grid ||
      oldDelegate.label != label ||
      oldDelegate.direction != direction;
}

class _ChartPoint {
  const _ChartPoint(this.label, this.value, {this.detailLabel});

  final String label;
  final int value;
  final String? detailLabel;
}

class _StatItem {
  const _StatItem(this.icon, this.value, this.label);

  final IconData icon;
  final String value;
  final String label;
}
