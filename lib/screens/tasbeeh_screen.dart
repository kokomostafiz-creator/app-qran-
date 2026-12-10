import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../app_settings.dart';
import '../data/activity.dart';

/// A locally saved list of personal adhkar with a count and an optional goal.
class TasbeehScreen extends StatefulWidget {
  const TasbeehScreen({super.key});

  @override
  State<TasbeehScreen> createState() => _TasbeehScreenState();
}

class _TasbeehScreenState extends State<TasbeehScreen> {
  static const _listKey = 'tasbeeh_items_v2';
  static const _selectedKey = 'tasbeeh_selected_v2';
  static const _legacyText = 'tasbeeh_text';
  static const _legacyCount = 'tasbeeh_count';
  static const _legacyTarget = 'tasbeeh_target';

  SharedPreferences? _prefs;
  final List<_Dhikr> _items = [];
  String? _selectedId;
  bool _loading = true;

  _Dhikr? get _selected {
    for (final item in _items) {
      if (item.id == _selectedId) return item;
    }
    return _items.isEmpty ? null : _items.first;
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_listKey);
    final loaded = <_Dhikr>[];
    if (raw != null) {
      try {
        loaded.addAll((jsonDecode(raw) as List)
            .map((item) => _Dhikr.fromJson(item as Map<String, dynamic>)));
      } catch (_) {}
    }
    if (loaded.isEmpty) {
      loaded.add(_Dhikr(
        id: 'default',
        text: prefs.getString(_legacyText) ?? 'سُبْحَانَ اللَّهِ وَبِحَمْدِهِ',
        translation: '',
        count: prefs.getInt(_legacyCount) ?? 0,
        target: prefs.getInt(_legacyTarget) ?? 100,
      ));
      await prefs.setString(
          _listKey, jsonEncode(loaded.map((e) => e.toJson()).toList()));
    }
    if (!mounted) return;
    setState(() {
      _prefs = prefs;
      _items
        ..clear()
        ..addAll(loaded);
      _selectedId = prefs.getString(_selectedKey);
      _selectedId ??= loaded.first.id;
      _loading = false;
    });
  }

  Future<void> _save() async {
    final prefs = _prefs;
    if (prefs == null) return;
    await prefs.setString(
        _listKey, jsonEncode(_items.map((e) => e.toJson()).toList()));
    if (_selectedId != null) await prefs.setString(_selectedKey, _selectedId!);
  }

  Future<void> _addOrEdit({_Dhikr? existing}) async {
    final english = SettingsScope.of(context).isEnglish;
    final textController = TextEditingController(text: existing?.text ?? '');
    final translationController =
        TextEditingController(text: existing?.translation ?? '');
    final targetController = TextEditingController(
        text: existing == null || existing.target == 0
            ? ''
            : '${existing.target}');
    final result = await showDialog<_Dhikr>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(existing == null
            ? (english ? 'Add dhikr' : 'إضافة ذكر')
            : (english ? 'Edit dhikr' : 'تعديل الذكر')),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: textController,
                autofocus: true,
                textDirection: TextDirection.rtl,
                textAlign: TextAlign.right,
                decoration:
                    InputDecoration(labelText: english ? 'Dhikr' : 'الذكر'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: translationController,
                textDirection: TextDirection.ltr,
                decoration: InputDecoration(
                    labelText: english
                        ? 'Translation (optional)'
                        : 'الترجمة (اختياري)'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: targetController,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                    labelText: english ? 'Goal (optional)' : 'الهدف (اختياري)'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(english ? 'Cancel' : 'إلغاء')),
          FilledButton(
            onPressed: () {
              final text = textController.text.trim();
              if (text.isEmpty) return;
              Navigator.pop(
                context,
                _Dhikr(
                  id: existing?.id ??
                      DateTime.now().microsecondsSinceEpoch.toString(),
                  text: text,
                  translation: translationController.text.trim(),
                  count: existing?.count ?? 0,
                  target: (int.tryParse(targetController.text) ?? 0)
                      .clamp(0, 10000000)
                      .toInt(),
                ),
              );
            },
            child: Text(english ? 'Save' : 'حفظ'),
          ),
        ],
      ),
    );
    textController.dispose();
    translationController.dispose();
    targetController.dispose();
    if (result == null) return;
    setState(() {
      final index = _items.indexWhere((item) => item.id == result.id);
      if (index < 0) {
        _items.add(result);
        _selectedId = result.id;
      } else {
        _items[index] = result;
      }
    });
    await _save();
  }

  Future<void> _changeCount(int delta) async {
    final item = _selected;
    if (item == null) return;
    if (delta < 0 && item.count == 0) return;
    if (delta > 0) {
      if ((item.count + 1) % 33 == 0 ||
          (item.target > 0 && item.count + 1 == item.target)) {
        HapticFeedback.heavyImpact();
      } else {
        HapticFeedback.lightImpact();
      }
    }
    setState(() => item.count += delta);
    if (delta > 0) await Activity.addTasbeeh();
    await _save();
    if (delta > 0 && item.target > 0 && item.count == item.target && mounted) {
      final english = SettingsScope.of(context).isEnglish;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(
            content: Text(english ? 'Goal reached' : 'تم الوصول للهدف')));
    }
  }

  Future<void> _reset() async {
    final item = _selected;
    if (item == null) return;
    setState(() => item.count = 0);
    await _save();
  }

  Future<void> _removeSelected() async {
    if (_items.length <= 1) return;
    final english = SettingsScope.of(context).isEnglish;
    final item = _selected;
    if (item == null) return;
    final approved = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(english ? 'Delete this dhikr?' : 'حذف هذا الذكر؟'),
        content: Text(item.text, textDirection: TextDirection.rtl),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(english ? 'Cancel' : 'إلغاء')),
          FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(english ? 'Delete' : 'حذف')),
        ],
      ),
    );
    if (approved != true) return;
    setState(() {
      _items.removeWhere((entry) => entry.id == item.id);
      _selectedId = _items.first.id;
    });
    await _save();
  }

  @override
  Widget build(BuildContext context) {
    final english = SettingsScope.of(context).isEnglish;
    final colors = Theme.of(context).colorScheme;
    final item = _selected;
    return Scaffold(
      appBar: AppBar(
        title: Text(english ? 'Tasbeeh' : 'المسبحة'),
        actions: [
          IconButton(
              tooltip: english ? 'Edit dhikr' : 'تعديل الذكر',
              onPressed: item == null ? null : () => _addOrEdit(existing: item),
              icon: const Icon(Icons.edit_outlined)),
          IconButton(
              tooltip: english ? 'Delete dhikr' : 'حذف الذكر',
              onPressed: _items.length <= 1 ? null : _removeSelected,
              icon: const Icon(Icons.delete_outline)),
          IconButton(
              tooltip: english ? 'Add dhikr' : 'إضافة ذكر',
              onPressed: _addOrEdit,
              icon: const Icon(Icons.add_circle_outline)),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : item == null
              ? const SizedBox.shrink()
              : ListView(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
                  children: [
                    if (_items.length > 1)
                      DropdownButtonFormField<String>(
                        initialValue: _selectedId,
                        decoration: InputDecoration(
                            labelText:
                                english ? 'Saved adhkar' : 'الأذكار المحفوظة'),
                        items: [
                          for (final entry in _items)
                            DropdownMenuItem(
                                value: entry.id,
                                child: Text(entry.text,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    textDirection: TextDirection.rtl))
                        ],
                        onChanged: (id) async {
                          if (id == null) return;
                          setState(() => _selectedId = id);
                          await _save();
                        },
                      ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.fromLTRB(18, 22, 18, 18),
                      decoration: BoxDecoration(
                        color: colors.surface,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(
                            color: colors.primary.withValues(alpha: .34)),
                        boxShadow: [
                          BoxShadow(
                              color: colors.shadow.withValues(alpha: .12),
                              blurRadius: 16,
                              offset: const Offset(0, 8))
                        ],
                      ),
                      child: Column(
                        children: [
                          Text(item.text,
                              textAlign: TextAlign.center,
                              textDirection: TextDirection.rtl,
                              style: TextStyle(
                                  fontFamily: 'Amiri',
                                  fontSize: 26,
                                  fontWeight: FontWeight.bold,
                                  color: colors.onSurface)),
                          if (item.translation.isNotEmpty) ...[
                            const SizedBox(height: 14),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                  color: colors.surfaceContainerHighest
                                      .withValues(alpha: .45),
                                  borderRadius: BorderRadius.circular(16)),
                              child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(english ? 'Translation' : 'الترجمة',
                                        style: TextStyle(
                                            color: colors.primary,
                                            fontWeight: FontWeight.bold)),
                                    const SizedBox(height: 5),
                                    Text(item.translation,
                                        textDirection: TextDirection.ltr,
                                        style: const TextStyle(
                                            fontSize: 17, height: 1.45)),
                                  ]),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                          color: colors.surface,
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(
                              color: colors.primary.withValues(alpha: .30))),
                      child: Column(children: [
                        Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(english ? 'Goal: ' : 'الهدف: ',
                                  style: TextStyle(
                                      color: colors.onSurfaceVariant)),
                              Text(
                                  item.target == 0
                                      ? (english ? 'open' : 'مفتوح')
                                      : '${item.target}',
                                  style: TextStyle(
                                      color: colors.onSurface,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 18)),
                              IconButton(
                                  tooltip:
                                      english ? 'Change goal' : 'تغيير الهدف',
                                  onPressed: () => _addOrEdit(existing: item),
                                  icon:
                                      Icon(Icons.tune, color: colors.primary)),
                            ]),
                        const SizedBox(height: 10),
                        Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              IconButton.filledTonal(
                                  tooltip:
                                      english ? 'Decrease by one' : 'ناقص واحد',
                                  onPressed: item.count == 0
                                      ? null
                                      : () => _changeCount(-1),
                                  icon: const Icon(Icons.remove)),
                              const SizedBox(width: 12),
                              Expanded(
                                child: InkWell(
                                  customBorder: const CircleBorder(),
                                  onTap: () => _changeCount(1),
                                  child: AspectRatio(
                                    aspectRatio: 1,
                                    child: ConstrainedBox(
                                      constraints:
                                          const BoxConstraints(maxHeight: 208),
                                      child: Container(
                                        alignment: Alignment.center,
                                        decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            color: colors.primary
                                                .withValues(alpha: .12),
                                            border: Border.all(
                                                color: colors.primary,
                                                width: 3)),
                                        child: Column(
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            children: [
                                              Text('${item.count}',
                                                  style: TextStyle(
                                                      fontSize: 55,
                                                      fontWeight:
                                                          FontWeight.bold,
                                                      color: colors.primary)),
                                              Text(
                                                  item.target > 0
                                                      ? '${english ? 'Goal' : 'الهدف'}: ${item.target}'
                                                      : (english
                                                          ? 'No goal'
                                                          : 'بدون هدف'),
                                                  style: TextStyle(
                                                      color: colors
                                                          .onSurfaceVariant)),
                                            ]),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              IconButton.filledTonal(
                                  tooltip:
                                      english ? 'Reset count' : 'تصفير العداد',
                                  onPressed: _reset,
                                  icon: const Icon(Icons.restart_alt)),
                            ]),
                        const SizedBox(height: 8),
                        Text(
                            english
                                ? 'Tap the circle to add one'
                                : 'اضغط على الدائرة لإضافة واحد',
                            style: TextStyle(color: colors.onSurfaceVariant)),
                      ]),
                    ),
                  ],
                ),
    );
  }
}

class _Dhikr {
  _Dhikr(
      {required this.id,
      required this.text,
      required this.translation,
      required this.count,
      required this.target});

  final String id;
  final String text;
  final String translation;
  int count;
  int target;

  Map<String, Object> toJson() => {
        'id': id,
        'text': text,
        'translation': translation,
        'count': count,
        'target': target
      };

  factory _Dhikr.fromJson(Map<String, dynamic> json) => _Dhikr(
        id: json['id'] as String? ??
            DateTime.now().microsecondsSinceEpoch.toString(),
        text: json['text'] as String? ?? '',
        translation: json['translation'] as String? ?? '',
        count: (json['count'] as num?)?.toInt() ?? 0,
        target: (json['target'] as num?)?.toInt() ?? 0,
      );
}
