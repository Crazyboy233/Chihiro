import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../constants/app_tokens.dart';
import '../../constants/icons.dart';
import '../../constants/palettes.dart';
import '../../models/schedule.dart';
import '../../providers/schedule_provider.dart';
import '../../providers/theme_provider.dart';
import '../../widgets/app_background.dart';
import '../../widgets/app_icon.dart';
import '../../widgets/app_ui.dart';

class AddScheduleScreen extends StatefulWidget {
  final DateTime? selectedDate;
  final Schedule? schedule;

  const AddScheduleScreen({super.key, this.selectedDate, this.schedule});

  bool get isEditing => schedule != null;

  @override
  State<AddScheduleScreen> createState() => _AddScheduleScreenState();
}

class _AddScheduleScreenState extends State<AddScheduleScreen> {
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();

  late DateTime _selectedDate;
  late DateTime _endDate;
  TimeOfDay? _startTime;
  TimeOfDay? _endTime;
  bool _isAllDay = false;
  bool _isMultiDay = false;
  late String _selectedColor;

  List<AppSwatch> _palette(BuildContext context) {
    final tp = context.watch<ThemeProvider>();
    final dark = Theme.of(context).brightness == Brightness.dark;
    return AppPalettes.schedule(tp.themeId, dark);
  }

  @override
  void initState() {
    super.initState();
    if (widget.isEditing) {
      final s = widget.schedule!;
      _titleController.text = s.title;
      _descriptionController.text = s.description ?? '';
      _selectedDate = DateTime.now();
      _endDate = _selectedDate;
      try {
        final start = DateTime.parse(s.startTime);
        _selectedDate = DateTime(start.year, start.month, start.day);
        _endDate = _selectedDate;
        _startTime = TimeOfDay(hour: start.hour, minute: start.minute);
        if (s.endTime != null && s.endTime!.isNotEmpty) {
          final e = DateTime.parse(s.endTime!);
          final endDay = DateTime(e.year, e.month, e.day);
          if (endDay != _selectedDate) {
            _isMultiDay = true;
            _endDate = endDay;
            _isAllDay = true;
          } else {
            _endTime = TimeOfDay(hour: e.hour, minute: e.minute);
          }
        }
        if (s.isAllDay == 1) {
          _isAllDay = true;
        }
      } catch (_) {
        _startTime = const TimeOfDay(hour: 9, minute: 0);
      }
      _selectedColor = s.color ?? '';
    } else {
      _selectedDate = widget.selectedDate ?? DateTime.now();
      _selectedDate = DateTime(_selectedDate.year, _selectedDate.month, _selectedDate.day);
      _endDate = _selectedDate;
      _startTime = const TimeOfDay(hour: 9, minute: 0);
      _selectedColor = '';
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final palette = _palette(context);
    if (_selectedColor.isEmpty ||
        !palette.any((s) => s.hex == _selectedColor)) {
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
                        widget.isEditing ? '编辑日程' : '添加日程',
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
                      _inputCard(context),
                      const SizedBox(height: 12),
                      _noteCard(context),
                      const SizedBox(height: 12),
                      _colorCard(context, palette),
                      const SizedBox(height: 12),
                      _optionsCard(context),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 20),
                child: PrimaryButton(
                  label: widget.isEditing ? '保存' : '添加',
                  onTap: _submit,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _inputCard(BuildContext context) {
    final t = context.tokens;
    return AppCard(
      radius: 18,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: t.soft,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Center(
              child: AppIcon(AppIcons.text, size: 17, color: t.primary),
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: TextField(
              controller: _titleController,
              style: TextStyle(
                fontSize: 15.5,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.1,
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
                hintText: '日程标题',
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

  Widget _noteCard(BuildContext context) {
    final t = context.tokens;
    return AppCard(
      radius: 18,
      padding: const EdgeInsets.fromLTRB(14, 11, 14, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '添加备注（可选）',
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.2,
              color: t.ink3,
            ),
          ),
          const SizedBox(height: 4),
          TextField(
            controller: _descriptionController,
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
              hintText: '写点备注...',
              hintStyle: TextStyle(fontSize: 13.5, height: 1.45, color: t.ink3),
            ),
          ),
        ],
      ),
    );
  }

  Widget _colorCard(BuildContext context, List<AppSwatch> palette) {
    final t = context.tokens;
    return AppCard(
      radius: 18,
      padding: const EdgeInsets.fromLTRB(14, 11, 14, 13),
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
              const size = 32.0;
              const perRow = 8;
              final gap = (constraints.maxWidth - perRow * size) / (perRow - 1);
              final rows = <Widget>[];
              for (var start = 0; start < palette.length; start += perRow) {
                final row = <Widget>[];
                for (var i = start; i < start + perRow && i < palette.length; i++) {
                  final s = palette[i];
                  final on = s.hex == _selectedColor;
                  row.add(
                    GestureDetector(
                      onTap: () => setState(() => _selectedColor = s.hex),
                      child: Container(
                        width: size,
                        height: size,
                        decoration: BoxDecoration(
                          color: s.color,
                          shape: BoxShape.circle,
                          boxShadow: on
                              ? [
                                  BoxShadow(
                                    color: t.ringGap,
                                    spreadRadius: 3,
                                  ),
                                  BoxShadow(
                                    color: t.primary.withValues(alpha: 0.45),
                                    spreadRadius: 5,
                                  ),
                                ]
                              : [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.05),
                                    spreadRadius: 0.5,
                                  ),
                                ],
                        ),
                        child: on
                            ? Center(
                                child: AppIcon(
                                  AppIcons.checkPlain,
                                  size: 14,
                                  color: s.check,
                                  strokeWidth: 2.9,
                                ),
                              )
                            : null,
                      ),
                    ),
                  );
                  if (i - start < perRow - 1 && i != palette.length - 1) {
                    row.add(SizedBox(width: gap));
                  }
                }
                rows.add(Row(children: row));
                if (start + perRow < palette.length) {
                  rows.add(const SizedBox(height: 9));
                }
              }
              return Column(children: rows);
            },
          ),
        ],
      ),
    );
  }

  Widget _optionsCard(BuildContext context) {
    final t = context.tokens;
    return AppCard(
      radius: 18,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: Column(
        children: [
          _optRow(
            context,
            icon: AppIcons.navCal,
            title: '跨天',
            trailing: AppSwitch(
              value: _isMultiDay,
              onChanged: (v) {
                setState(() {
                  _isMultiDay = v;
                  if (v) {
                    _isAllDay = true;
                    if (_endDate.isBefore(_selectedDate)) _endDate = _selectedDate;
                  }
                });
              },
            ),
          ),
          if (_isMultiDay) ...[
            Divider(height: 1, thickness: 1, color: t.line2),
            _optRow(
              context,
              icon: AppIcons.navCal,
              title: '开始日期',
              trailing: _valueChev(
                context,
                '${_selectedDate.year}年${_selectedDate.month}月${_selectedDate.day}日',
              ),
              onTap: _pickStartDate,
            ),
            Divider(height: 1, thickness: 1, color: t.line2),
            _optRow(
              context,
              icon: AppIcons.navCal,
              title: '结束日期',
              trailing: _valueChev(
                context,
                '${_endDate.year}年${_endDate.month}月${_endDate.day}日',
              ),
              onTap: _pickEndDate,
            ),
          ] else ...[
            Divider(height: 1, thickness: 1, color: t.line2),
            _optRow(
              context,
              icon: AppIcons.navCal,
              title: '日期',
              trailing: _valueChev(
                context,
                '${_selectedDate.year}年${_selectedDate.month}月${_selectedDate.day}日',
              ),
              onTap: _pickStartDate,
            ),
          ],
          Divider(height: 1, thickness: 1, color: t.line2),
          _optRow(
            context,
            icon: AppIcons.clock,
            title: '全天',
            trailing: AppSwitch(
              value: _isAllDay,
              onChanged: (v) => setState(() => _isAllDay = v),
            ),
          ),
          if (!_isAllDay) ...[
            Divider(height: 1, thickness: 1, color: t.line2),
            _optRow(
              context,
              icon: AppIcons.clock,
              title: '开始时间',
              trailing: _valueChev(context, _fmtTime(_startTime ?? const TimeOfDay(hour: 9, minute: 0))),
              onTap: _pickStartTime,
            ),
            Divider(height: 1, thickness: 1, color: t.line2),
            _optRow(
              context,
              icon: AppIcons.clock,
              title: '结束时间',
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (_endTime != null)
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => setState(() => _endTime = null),
                      child: Padding(
                        padding: const EdgeInsets.only(right: 6, top: 4, bottom: 4),
                        child: AppIcon(AppIcons.x, size: 13, color: t.ink3, strokeWidth: 2.1),
                      ),
                    ),
                  _valueChev(
                    context,
                    _endTime == null ? '不设置' : _fmtTime(_endTime!),
                    muted: _endTime == null,
                  ),
                ],
              ),
              onTap: _pickEndTime,
            ),
          ],
        ],
      ),
    );
  }

  Widget _optRow(
    BuildContext context, {
    required String icon,
    required String title,
    required Widget trailing,
    VoidCallback? onTap,
  }) {
    final t = context.tokens;
    final row = Padding(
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
            child: Center(child: AppIcon(icon, size: 17, color: t.primary)),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Text(
              title,
              style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: t.ink),
            ),
          ),
          trailing,
        ],
      ),
    );
    if (onTap == null) return ConstrainedBox(constraints: const BoxConstraints(minHeight: 54), child: row);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: ConstrainedBox(constraints: const BoxConstraints(minHeight: 54), child: row),
    );
  }

  Widget _valueChev(BuildContext context, String text, {bool muted = false}) {
    final t = context.tokens;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          text,
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: muted ? FontWeight.w500 : FontWeight.w700,
            fontFeatures: const [FontFeature.tabularFigures()],
            color: muted ? t.ink3 : t.deep,
          ),
        ),
        const SizedBox(width: 2),
        AppIcon(AppIcons.chevRight, size: 15, color: t.ink3, strokeWidth: 2.1),
      ],
    );
  }

  String _fmtTime(TimeOfDay tod) =>
      '${tod.hour.toString().padLeft(2, '0')}:${tod.minute.toString().padLeft(2, '0')}';

  Future<void> _pickStartDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null && mounted) {
      setState(() {
        _selectedDate = DateTime(picked.year, picked.month, picked.day);
        if (_endDate.isBefore(_selectedDate)) _endDate = _selectedDate;
      });
    }
  }

  Future<void> _pickEndDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _endDate.isBefore(_selectedDate) ? _selectedDate : _endDate,
      firstDate: _selectedDate,
      lastDate: DateTime(2100),
    );
    if (picked != null && mounted) {
      setState(() => _endDate = DateTime(picked.year, picked.month, picked.day));
    }
  }

  Future<void> _pickStartTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _startTime ?? const TimeOfDay(hour: 9, minute: 0),
    );
    if (picked != null && mounted) setState(() => _startTime = picked);
  }

  Future<void> _pickEndTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _endTime ?? _startTime ?? const TimeOfDay(hour: 10, minute: 0),
    );
    if (picked != null && mounted) setState(() => _endTime = picked);
  }

  Future<void> _delete() async {
    final s = widget.schedule;
    if (s == null || s.id == null) return;
    final ok = await showAppConfirm(
      context,
      title: '删除日程',
      message: '确定删除「${s.title}」吗？',
      confirmLabel: '删除',
      danger: true,
    );
    if (!ok || !mounted) return;
    await context.read<ScheduleProvider>().deleteSchedule(s.id!);
    if (mounted) Navigator.pop(context);
  }

  Future<void> _submit() async {
    final t = context.tokens;
    final title = _titleController.text.trim();
    if (title.isEmpty) {
      _toast('请输入日程标题', t.error);
      return;
    }
    if (_isMultiDay && _endDate.isBefore(_selectedDate)) {
      _toast('结束日期不能早于开始日期', t.error);
      return;
    }
    final now = DateTime.now();
    final startDateTime = DateTime(
      _selectedDate.year,
      _selectedDate.month,
      _selectedDate.day,
      _isAllDay ? 0 : (_startTime?.hour ?? 0),
      _isAllDay ? 0 : (_startTime?.minute ?? 0),
    );
    final endDateTime = _isMultiDay
        ? DateTime(_endDate.year, _endDate.month, _endDate.day, 23, 59, 59)
        : (!_isAllDay && _endTime != null
            ? DateTime(
                _selectedDate.year,
                _selectedDate.month,
                _selectedDate.day,
                _endTime!.hour,
                _endTime!.minute,
              )
            : null);
    final schedule = Schedule(
      id: widget.schedule?.id,
      title: title,
      description: _descriptionController.text.trim().isEmpty
          ? null
          : _descriptionController.text.trim(),
      startTime: startDateTime.toIso8601String(),
      endTime: endDateTime?.toIso8601String(),
      isAllDay: (_isAllDay || _isMultiDay) ? 1 : 0,
      color: _selectedColor,
      createdAt: widget.schedule?.createdAt ?? now.toIso8601String(),
      updatedAt: now.toIso8601String(),
    );
    final provider = context.read<ScheduleProvider>();
    try {
      if (widget.isEditing) {
        await provider.updateSchedule(schedule);
      } else {
        await provider.addSchedule(schedule);
      }
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) _toast('${widget.isEditing ? '更新' : '添加'}日程失败: $e', t.error);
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
