import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../constants/app_tokens.dart';
import '../../constants/icons.dart';
import '../../constants/palettes.dart';
import '../../models/habit_goal.dart';
import '../../providers/habit_provider.dart';
import '../../providers/theme_provider.dart';
import '../../widgets/app_background.dart';
import '../../widgets/app_icon.dart';
import '../../widgets/app_ui.dart';

class AddHabitScreen extends StatefulWidget {
  final HabitGoal? goal;

  const AddHabitScreen({super.key, this.goal});

  bool get isEditing => goal != null;

  @override
  State<AddHabitScreen> createState() => _AddHabitScreenState();
}

class _AddHabitScreenState extends State<AddHabitScreen> {
  final _nameController = TextEditingController();
  final _descController = TextEditingController();

  String _selectedIcon = 'l-target';
  String _selectedColor = '';
  String _selectedFrequency = 'daily';
  int _intervalDays = 2;
  late DateTime _startDate;
  DateTime? _endDate;
  final Set<int> _selectedWeekdays = {1, 2, 3, 4, 5};

  List<AppSwatch> _palette(BuildContext context) {
    final tp = context.watch<ThemeProvider>();
    final dark = Theme.of(context).brightness == Brightness.dark;
    return AppPalettes.habit(tp.themeId, dark);
  }

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _startDate = DateTime(now.year, now.month, now.day);
    if (widget.isEditing) {
      final g = widget.goal!;
      _nameController.text = g.name;
      _descController.text = g.description ?? '';
      _selectedIcon = AppIcons.habitIcons.contains(g.icon)
          ? g.icon
          : AppIcons.habitIconName(g.icon);
      if (!AppIcons.habitIcons.contains(_selectedIcon)) _selectedIcon = 'l-target';
      _selectedColor = g.color;
      _selectedFrequency = g.frequency;
      _intervalDays = g.customIntervalDays ?? 2;
      try {
        final s = g.startDate.split('-');
        _startDate = DateTime(int.parse(s[0]), int.parse(s[1]), int.parse(s[2]));
      } catch (_) {}
      if (g.endDate != null && g.endDate!.isNotEmpty) {
        try {
          final e = g.endDate!.split('-');
          _endDate = DateTime(int.parse(e[0]), int.parse(e[1]), int.parse(e[2]));
        } catch (_) {}
      }
      if (g.targetDays != null && g.targetDays!.isNotEmpty) {
        final list = g.targetDays!
            .split(',')
            .map((e) => int.tryParse(e))
            .whereType<int>()
            .toSet();
        if (list.isNotEmpty) {
          _selectedWeekdays
            ..clear()
            ..addAll(list);
        }
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final palette = _palette(context);
    if (_selectedColor.isEmpty || !palette.any((p) => p.hex == _selectedColor)) {
      _selectedColor = palette.first.hex;
    }

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: AppBackground(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
                child: Row(
                  children: [
                    AppXButton(onTap: () => Navigator.pop(context)),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        widget.isEditing ? '编辑打卡目标' : '新建打卡目标',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.5,
                          color: t.ink,
                        ),
                      ),
                    ),
                    if (widget.isEditing)
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: _delete,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                          child: Text(
                            '删除',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: t.error,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 2, 16, 8),
                  child: Column(
                    children: [
                      _nameCard(context),
                      const SizedBox(height: 8),
                      _descCard(context),
                      const SizedBox(height: 8),
                      _iconCard(context),
                      const SizedBox(height: 8),
                      _colorCard(context, palette),
                      const SizedBox(height: 8),
                      _dateCard(context),
                      const SizedBox(height: 8),
                      _freqCard(context),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 20),
                child: PrimaryButton(
                  label: widget.isEditing ? '保存' : '创建目标',
                  onTap: _submit,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _nameCard(BuildContext context) {
    final t = context.tokens;
    return AppCard(
      radius: 18,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: t.soft,
              borderRadius: BorderRadius.circular(13),
              border: Border.all(color: t.primary.withValues(alpha: 0.22)),
            ),
            child: Center(
              child: AppIcon(_selectedIcon, size: 22, color: t.primary),
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: TextField(
              controller: _nameController,
              style: TextStyle(
                fontSize: 15.5,
                fontWeight: FontWeight.w700,
                color: t.ink,
              ),
              decoration: InputDecoration(
                isDense: true,
                filled: false,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                disabledBorder: InputBorder.none,
                contentPadding: EdgeInsets.zero,
                hintText: '目标名称',
                hintStyle: TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w600,
                  color: t.ink3,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _descCard(BuildContext context) {
    final t = context.tokens;
    return AppCard(
      radius: 18,
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 11),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '描述（可选）',
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.2,
              color: t.ink3,
            ),
          ),
          const SizedBox(height: 4),
          TextField(
            controller: _descController,
            maxLines: 2,
            style: TextStyle(fontSize: 13.5, height: 1.45, color: t.ink2),
            decoration: InputDecoration(
              isDense: true,
              filled: false,
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              disabledBorder: InputBorder.none,
              contentPadding: EdgeInsets.zero,
              hintText: '写点描述...',
              hintStyle: TextStyle(fontSize: 13.5, height: 1.45, color: t.ink3),
            ),
          ),
        ],
      ),
    );
  }

  Widget _iconCard(BuildContext context) {
    final t = context.tokens;
    const cell = 38.0;
    const cols = 7;
    return AppCard(
      radius: 18,
      padding: const EdgeInsets.fromLTRB(14, 11, 14, 11),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '图标',
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.1,
              color: t.ink,
            ),
          ),
          const SizedBox(height: 9),
          LayoutBuilder(
            builder: (context, constraints) {
              final gap = (constraints.maxWidth - cols * cell) / (cols - 1);
              final rows = <Widget>[];
              for (var start = 0; start < AppIcons.habitIcons.length; start += cols) {
                final children = <Widget>[];
                for (var i = start; i < start + cols && i < AppIcons.habitIcons.length; i++) {
                  final icon = AppIcons.habitIcons[i];
                  final on = icon == _selectedIcon;
                  children.add(
                    GestureDetector(
                      onTap: () => setState(() => _selectedIcon = icon),
                      child: Container(
                        width: cell,
                        height: cell,
                        decoration: BoxDecoration(
                          color: on ? t.surface : t.surface2,
                          borderRadius: BorderRadius.circular(11),
                          border: on ? null : Border.all(color: t.line2),
                          boxShadow: on
                              ? [
                                  BoxShadow(
                                    color: t.primary,
                                    spreadRadius: 2,
                                    blurRadius: 0,
                                  ),
                                  BoxShadow(
                                    color: t.primary.withValues(alpha: 0.22),
                                    blurRadius: 12,
                                    offset: const Offset(0, 6),
                                  ),
                                ]
                              : null,
                        ),
                        child: Center(
                          child: AppIcon(
                            icon,
                            size: on ? 21 : 20,
                            color: t.primary,
                          ),
                        ),
                      ),
                    ),
                  );
                  if (i - start < cols - 1 && i != AppIcons.habitIcons.length - 1) {
                    children.add(SizedBox(width: gap));
                  }
                }
                rows.add(Row(children: children));
                if (start + cols < AppIcons.habitIcons.length) {
                  rows.add(const SizedBox(height: 6));
                }
              }
              return Column(children: rows);
            },
          ),
        ],
      ),
    );
  }

  Widget _colorCard(BuildContext context, List<AppSwatch> palette) {
    final t = context.tokens;
    const cell = 28.0;
    const cols = 8;
    return AppCard(
      radius: 18,
      padding: const EdgeInsets.fromLTRB(14, 11, 14, 11),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '颜色',
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.1,
              color: t.ink,
            ),
          ),
          const SizedBox(height: 9),
          LayoutBuilder(
            builder: (context, constraints) {
              final gap = (constraints.maxWidth - cols * cell) / (cols - 1);
              final rows = <Widget>[];
              for (var start = 0; start < palette.length; start += cols) {
                final children = <Widget>[];
                for (var j = 0; j < cols; j++) {
                  final idx = start + j;
                  if (idx < palette.length) {
                    final s = palette[idx];
                    final on = s.hex == _selectedColor;
                    children.add(
                      GestureDetector(
                        onTap: () => setState(() => _selectedColor = s.hex),
                        child: Container(
                          width: cell,
                          height: cell,
                          decoration: BoxDecoration(
                            color: s.color,
                            shape: BoxShape.circle,
                            boxShadow: on
                                ? [
                                    BoxShadow(color: t.ringGap, spreadRadius: 3),
                                    BoxShadow(
                                      color: t.primary.withValues(alpha: 0.45),
                                      spreadRadius: 5,
                                    ),
                                  ]
                                : [
                                    BoxShadow(
                                      color: Colors.black.withValues(alpha: 0.04),
                                      spreadRadius: 0.5,
                                    ),
                                  ],
                          ),
                          child: on
                              ? Center(
                                  child: AppIcon(
                                    AppIcons.checkPlain,
                                    size: 12,
                                    color: s.check,
                                    strokeWidth: 2.9,
                                  ),
                                )
                              : null,
                        ),
                      ),
                    );
                  } else {
                    children.add(const SizedBox(width: cell));
                  }
                  if (j < cols - 1) children.add(SizedBox(width: gap));
                }
                rows.add(Row(children: children));
                if (start + cols < palette.length) {
                  rows.add(const SizedBox(height: 7));
                }
              }
              return Column(children: rows);
            },
          ),
        ],
      ),
    );
  }

  Widget _dateCard(BuildContext context) {
    final t = context.tokens;
    return AppCard(
      radius: 18,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: Column(
        children: [
          _dateRow(
            context,
            label: '开始日期',
            value: '${_startDate.year}年${_startDate.month}月${_startDate.day}日',
            onPick: _pickStartDate,
          ),
          Divider(height: 1, thickness: 1, color: t.line2),
          _dateRow(
            context,
            label: '截止日期',
            value: _endDate == null
                ? '不设置（长期目标）'
                : '${_endDate!.year}年${_endDate!.month}月${_endDate!.day}日',
            muted: _endDate == null,
            onPick: _pickEndDate,
            onClear: _endDate == null ? null : () => setState(() => _endDate = null),
          ),
        ],
      ),
    );
  }

  Widget _dateRow(
    BuildContext context, {
    required String label,
    required String value,
    required VoidCallback onPick,
    bool muted = false,
    VoidCallback? onClear,
  }) {
    final t = context.tokens;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onPick,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 9),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: t.soft,
                borderRadius: BorderRadius.circular(11),
              ),
              child: Center(
                child: AppIcon(AppIcons.navCal, size: 17, color: t.primary),
              ),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.2,
                      color: t.ink3,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    value,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: muted ? FontWeight.w500 : FontWeight.w700,
                      fontFeatures: const [FontFeature.tabularFigures()],
                      color: muted ? t.ink3 : t.ink,
                    ),
                  ),
                ],
              ),
            ),
            if (onClear != null)
              GestureDetector(
                onTap: onClear,
                behavior: HitTestBehavior.opaque,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                  child: AppIcon(AppIcons.x, size: 14, color: t.ink3, strokeWidth: 2.1),
                ),
              ),
            Container(
              height: 30,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: t.soft,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '选择',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: t.deep,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _freqCard(BuildContext context) {
    final t = context.tokens;
    const chips = [
      ('每天', 'daily'),
      ('工作日', 'weekdays'),
      ('每周', 'weekly'),
      ('自定义星期', 'custom'),
      ('每隔几天', 'interval'),
    ];
    return AppCard(
      radius: 18,
      padding: const EdgeInsets.fromLTRB(14, 11, 14, 11),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '打卡频率',
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.1,
              color: t.ink,
            ),
          ),
          const SizedBox(height: 7),
          Wrap(
            spacing: 5,
            runSpacing: 5,
            children: chips.map((c) {
              final on = _selectedFrequency == c.$2;
              return GestureDetector(
                onTap: () => setState(() => _selectedFrequency = c.$2),
                child: Container(
                  height: 28,
                  padding: const EdgeInsets.symmetric(horizontal: 9),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: on ? t.primary : t.surface2,
                    borderRadius: BorderRadius.circular(999),
                    boxShadow: on
                        ? [
                            BoxShadow(
                              color: t.primary.withValues(alpha: 0.26),
                              blurRadius: 12,
                              offset: const Offset(0, 6),
                            ),
                          ]
                        : null,
                  ),
                  child: Text(
                    c.$1,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: on ? FontWeight.w800 : FontWeight.w600,
                      color: on ? t.onPrimary : t.ink2,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          if (_selectedFrequency == 'custom') ...[
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: List.generate(7, (i) {
                final day = i + 1;
                final on = _selectedWeekdays.contains(day);
                const names = ['一', '二', '三', '四', '五', '六', '日'];
                return GestureDetector(
                  onTap: () => setState(() {
                    if (on) {
                      _selectedWeekdays.remove(day);
                    } else {
                      _selectedWeekdays.add(day);
                    }
                  }),
                  child: Container(
                    width: 36,
                    height: 36,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: on ? t.primary : t.surface2,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: on ? t.primary : t.line),
                    ),
                    child: Text(
                      names[i],
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: on ? t.onPrimary : t.ink2,
                      ),
                    ),
                  ),
                );
              }),
            ),
          ],
          if (_selectedFrequency == 'interval') ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Text('每隔',
                    style: TextStyle(
                        fontSize: 14, fontWeight: FontWeight.w600, color: t.ink)),
                const SizedBox(width: 10),
                _stepperBtn(context, isPlus: false),
                const SizedBox(width: 10),
                Container(
                  width: 54,
                  height: 40,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: t.soft,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: t.primary.withValues(alpha: 0.3)),
                  ),
                  child: Text(
                    '$_intervalDays',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: t.primary,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                _stepperBtn(context, isPlus: true),
                const SizedBox(width: 10),
                Text('天',
                    style: TextStyle(
                        fontSize: 14, fontWeight: FontWeight.w600, color: t.ink)),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              '从 ${_startDate.year}年${_startDate.month}月${_startDate.day}日 开始，每过 $_intervalDays 天打卡一次',
              style: TextStyle(fontSize: 12, color: t.ink3),
            ),
          ],
        ],
      ),
    );
  }

  Widget _stepperBtn(BuildContext context, {required bool isPlus}) {
    final t = context.tokens;
    return GestureDetector(
      onTap: () {
        setState(() {
          if (isPlus) {
            if (_intervalDays < 30) _intervalDays++;
          } else {
            if (_intervalDays > 1) _intervalDays--;
          }
        });
      },
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: t.surface2,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: t.line),
        ),
        child: Center(
          child: isPlus
              ? AppIcon(AppIcons.plus, size: 17, color: t.ink2, strokeWidth: 2)
              : SizedBox(
                  width: 16,
                  height: 2,
                  child: DecoratedBox(decoration: BoxDecoration(color: t.ink2)),
                ),
        ),
      ),
    );
  }

  Future<void> _pickStartDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _startDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null && mounted) {
      setState(() {
        _startDate = DateTime(picked.year, picked.month, picked.day);
        if (_endDate != null && _endDate!.isBefore(_startDate)) _endDate = null;
      });
    }
  }

  Future<void> _pickEndDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _endDate ?? _startDate,
      firstDate: _startDate,
      lastDate: DateTime(2100),
    );
    if (picked != null && mounted) {
      setState(() => _endDate = DateTime(picked.year, picked.month, picked.day));
    }
  }

  String _formatDate(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Future<void> _delete() async {
    final g = widget.goal;
    if (g == null || g.id == null) return;
    final ok = await showAppConfirm(
      context,
      title: '删除目标',
      message: '确定删除「${g.name}」吗？相关打卡记录也会一并删除。',
      confirmLabel: '删除',
      danger: true,
    );
    if (!ok || !mounted) return;
    await context.read<HabitProvider>().deleteGoal(g.id!);
    if (mounted) Navigator.pop(context, true);
  }

  Future<void> _submit() async {
    final t = context.tokens;
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      _toast('请输入目标名称', t.error);
      return;
    }
    if (_endDate != null && _endDate!.isBefore(_startDate)) {
      _toast('截止日期不能早于开始日期', t.error);
      return;
    }
    final now = DateTime.now();
    String? targetDays;
    if (_selectedFrequency == 'custom') {
      final sorted = _selectedWeekdays.toList()..sort();
      targetDays = sorted.join(',');
    }
    final goal = HabitGoal(
      id: widget.goal?.id,
      name: name,
      description:
          _descController.text.trim().isEmpty ? null : _descController.text.trim(),
      icon: _selectedIcon,
      color: _selectedColor,
      frequency: _selectedFrequency,
      targetDays: targetDays,
      customIntervalDays:
          _selectedFrequency == 'interval' ? _intervalDays : null,
      startDate: _formatDate(_startDate),
      endDate: _endDate == null ? null : _formatDate(_endDate!),
      isActive: 1,
      createdAt: widget.goal?.createdAt ?? now.toIso8601String(),
      updatedAt: now.toIso8601String(),
    );
    final provider = context.read<HabitProvider>();
    try {
      if (widget.isEditing) {
        await provider.updateGoal(goal);
      } else {
        await provider.addGoal(goal);
      }
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) _toast('保存失败: $e', t.error);
    }
  }

  void _toast(String msg, Color color) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(msg), backgroundColor: color, behavior: SnackBarBehavior.floating),
      );
  }
}
