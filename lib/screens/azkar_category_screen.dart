import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../app_settings.dart';
import '../data/activity.dart';
import '../l10n.dart';
import 'azkar_screen.dart';

/// Shows one azkar category. Tap an item to count it; it stops at its target count.
class AzkarCategoryScreen extends StatefulWidget {
  const AzkarCategoryScreen({super.key, required this.category});

  final AzkarCategory category;

  @override
  State<AzkarCategoryScreen> createState() => _AzkarCategoryScreenState();
}

class _AzkarCategoryScreenState extends State<AzkarCategoryScreen> {
  late final List<int> _counts = List.filled(widget.category.items.length, 0);
  late final String _progressKey = 'azkar_progress_v1_${widget.category.id}';
  Future<void> _saveChain = Future<void>.value();
  bool _loadingProgress = true;

  @override
  void initState() {
    super.initState();
    _loadProgress();
  }

  Future<void> _loadProgress() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getStringList(_progressKey);
      if (!mounted) return;
      if (saved != null) {
        for (var i = 0; i < _counts.length && i < saved.length; i++) {
          _counts[i] = (int.tryParse(saved[i]) ?? 0)
              .clamp(0, widget.category.items[i].count)
              .toInt();
        }
      }
      setState(() => _loadingProgress = false);
    } catch (error) {
      debugPrint('Could not load adhkar progress: $error');
      if (mounted) setState(() => _loadingProgress = false);
    }
  }

  Future<void> _saveProgress() {
    final snapshot = _counts.map((count) => '$count').toList();
    _saveChain = _saveChain.then((_) async {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_progressKey, snapshot);
    });
    return _saveChain;
  }

  Future<void> _reset() async {
    setState(() => _counts.fillRange(0, _counts.length, 0));
    await _saveProgress();
  }

  @override
  Widget build(BuildContext context) {
    final settings = SettingsScope.of(context);
    final theme = Theme.of(context);
    final items = widget.category.items;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.category.title),
        actions: [
          IconButton(
            tooltip: context.tr('reset'),
            icon: const Icon(Icons.refresh),
            onPressed: _reset,
          ),
        ],
      ),
      body: ListView.builder(
        padding: const EdgeInsets.all(12),
        itemCount: items.length + 1,
        itemBuilder: (context, index) {
          if (index == items.length) {
            return Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                '${context.tr('source')}: ${widget.category.source}',
                style: theme.textTheme.bodySmall,
                textAlign: TextAlign.center,
              ),
            );
          }

          final item = items[index];
          final count = _counts[index];
          final done = count >= item.count;

          return Card(
            color: done ? theme.colorScheme.secondaryContainer : null,
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: done || _loadingProgress
                  ? null
                  : () {
                      setState(() => _counts[index]++);
                      unawaited(_saveProgress());
                      Activity.addAzkar(1);
                    },
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Text(
                      item.text,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          fontSize: settings.fontSize * 0.85, height: 1.8),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text('$count / ${item.count}',
                            style:
                                const TextStyle(fontWeight: FontWeight.bold)),
                        const SizedBox(width: 8),
                        done
                            ? Icon(Icons.check_circle,
                                color: theme.colorScheme.primary)
                            : Text(context.tr('tap_to_count'),
                                style: theme.textTheme.bodySmall),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
