import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../widgets/prayer_strip_banner.dart';

class _HifzTask {
  final String id;
  final String title;
  final String subtitle;
  bool done;

  _HifzTask({
    required this.id,
    required this.title,
    required this.subtitle,
    this.done = false,
  });
}

/// Focus & Hifz Timer screen (`التركيز والحفظ`) inspired by Bosalty:
/// top PrayerStripBanner, circular Pomodoro Hifz timer, and daily Hifz/Muraja'ah tasks.
class FocusScreen extends StatefulWidget {
  const FocusScreen({super.key});

  @override
  State<FocusScreen> createState() => _FocusScreenState();
}

class _FocusScreenState extends State<FocusScreen> {
  static const _kDoneTasksKey = 'focus_done_tasks_v1';

  int _selectedMinutes = 25;
  int _remainingSeconds = 25 * 60;
  bool _running = false;
  Timer? _timer;

  final List<_HifzTask> _tasks = [
    _HifzTask(
      id: 'wird_daily',
      title: 'حفظ الوجه الجديد — سورة الكهف',
      subtitle: '١٥ آية • تلاوة وتكرار',
    ),
    _HifzTask(
      id: 'murajaah_1',
      title: 'مراجعة الحزب السابق',
      subtitle: 'تثبيت المحفوظ مع الاستماع',
    ),
    _HifzTask(
      id: 'tadabbur',
      title: 'قراءة التفسير الميسر',
      subtitle: 'تدبر معاني آيات اليوم',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _loadDoneTasks();
  }

  Future<void> _loadDoneTasks() async {
    final prefs = await SharedPreferences.getInstance();
    final doneIds = prefs.getStringList(_kDoneTasksKey) ?? const [];
    if (!mounted) return;
    setState(() {
      for (final t in _tasks) {
        t.done = doneIds.contains(t.id);
      }
    });
  }

  Future<void> _saveDoneTasks() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      _kDoneTasksKey,
      _tasks.where((t) => t.done).map((t) => t.id).toList(),
    );
  }

  void _setDuration(int minutes) {
    _timer?.cancel();
    setState(() {
      _running = false;
      _selectedMinutes = minutes;
      _remainingSeconds = minutes * 60;
    });
  }

  void _toggleTimer() {
    if (_running) {
      _timer?.cancel();
      setState(() => _running = false);
      return;
    }

    setState(() => _running = true);
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_remainingSeconds <= 1) {
        timer.cancel();
        setState(() {
          _running = false;
          _remainingSeconds = _selectedMinutes * 60;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('أحسنت! أتممت جلسة التركيز والحفظ.')),
        );
      } else {
        setState(() => _remainingSeconds--);
      }
    });
  }

  void _resetTimer() {
    _timer?.cancel();
    setState(() {
      _running = false;
      _remainingSeconds = _selectedMinutes * 60;
    });
  }

  String _formatTime(int totalSeconds) {
    final m = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final s = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  Future<void> _showAddTaskDialog() async {
    final controller = TextEditingController();
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('إضافة مهمة حفظ'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(
            hintText: 'مثال: مراجعة سورة يس',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, controller.text.trim()),
            child: const Text('إضافة'),
          ),
        ],
      ),
    );
    if (result != null && result.isNotEmpty) {
      setState(() {
        _tasks.add(
          _HifzTask(
            id: 'custom_${DateTime.now().millisecondsSinceEpoch}',
            title: result,
            subtitle: 'مهمة حفظ ومراجعة',
          ),
        );
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final accent = cs.primary;
    final total = _selectedMinutes * 60;
    final progress = total > 0 ? 1.0 - (_remainingSeconds / total) : 0.0;

    return Scaffold(
      appBar: AppBar(
        title: const Text('التركيز والحفظ'),
        actions: [
          IconButton(
            tooltip: 'إضافة مهمة',
            icon: const Icon(Icons.add_task_rounded),
            onPressed: _showAddTaskDialog,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          const PrayerStripBanner(),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: cs.surface,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: accent.withValues(alpha: 0.25)),
            ),
            child: Column(
              children: [
                Text(
                  'مؤقت الحفظ والتدبر',
                  style: TextStyle(
                    fontFamily: 'Amiri',
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: cs.onSurface,
                  ),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: 190,
                  height: 190,
                  child: CustomPaint(
                    painter: _CircularTimerPainter(
                      progress: progress,
                      trackColor: accent.withValues(alpha: 0.14),
                      progressColor: accent,
                    ),
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _formatTime(_remainingSeconds),
                            style: TextStyle(
                              fontSize: 36,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1.5,
                              color: cs.onSurface,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _running ? 'جلسة نشطة' : 'جاهز للبدء',
                            style: TextStyle(
                              fontSize: 12,
                              color: accent,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [15, 25, 45].map((m) {
                    final selected = _selectedMinutes == m;
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 5),
                      child: ChoiceChip(
                        label: Text('$m د'),
                        selected: selected,
                        onSelected: (_) => _setDuration(m),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    IconButton.filledTonal(
                      onPressed: _resetTimer,
                      icon: const Icon(Icons.refresh_rounded),
                      tooltip: 'إعادة ضبط',
                    ),
                    const SizedBox(width: 14),
                    FilledButton.icon(
                      onPressed: _toggleTimer,
                      icon: Icon(_running
                          ? Icons.pause_rounded
                          : Icons.play_arrow_rounded),
                      label: Text(_running ? 'إيقاف مؤقت' : 'ابدأ الجلسة'),
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 24, vertical: 12),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Text(
                'مهام الحفظ والمراجعة',
                style: TextStyle(
                  fontFamily: 'Amiri',
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: cs.onSurface,
                ),
              ),
              const Spacer(),
              Text(
                '${_tasks.where((t) => t.done).length} / ${_tasks.length}',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: accent,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ..._tasks.map((task) {
            return Card(
              child: CheckboxListTile(
                value: task.done,
                activeColor: accent,
                onChanged: (val) {
                  setState(() => task.done = val ?? false);
                  _saveDoneTasks();
                },
                title: Text(
                  task.title,
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    decoration:
                        task.done ? TextDecoration.lineThrough : null,
                    color: task.done ? cs.onSurfaceVariant : cs.onSurface,
                  ),
                ),
                subtitle: Text(
                  task.subtitle,
                  style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}

class _CircularTimerPainter extends CustomPainter {
  final double progress;
  final Color trackColor;
  final Color progressColor;

  _CircularTimerPainter({
    required this.progress,
    required this.trackColor,
    required this.progressColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) / 2) - 8;
    const strokeWidth = 10.0;

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;

    final progressPaint = Paint()
      ..color = progressColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, radius, trackPaint);
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      2 * math.pi * progress.clamp(0.0, 1.0),
      false,
      progressPaint,
    );
  }

  @override
  bool shouldRepaint(_CircularTimerPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.progressColor != progressColor;
}
