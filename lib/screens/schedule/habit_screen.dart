import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../constants/app_tokens.dart';
import '../../constants/icons.dart';
import '../../models/habit_goal.dart';
import '../../providers/habit_provider.dart';
import '../../widgets/app_icon.dart';
import '../../widgets/app_ui.dart';
import 'add_habit_screen.dart';

class HabitScreen extends StatefulWidget {
  const HabitScreen({super.key});

  @override
  State<HabitScreen> createState() => _HabitScreenState();
}

class _HabitScreenState extends State<HabitScreen> {
  final ScrollController _scrollController = ScrollController();
  final GlobalKey _calendarKey = GlobalKey();
  int? _selectedGoalId;
  late DateTime _viewMonth;
  late DateTime _selectedDate;
  bool _initialLoadDone = false;
  bool _monthLoading = false;
  double _swipeDx = 0;

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _selectGoal(int? goalId) {
    if (_selectedGoalId == goalId) return;
    setState(() => _selectedGoalId = goalId);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctx = _calendarKey.currentContext;
      if (ctx == null) return;
      Scrollable.ensureVisible(
        ctx,
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
        alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtStart,
      );
    });
  }

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _viewMonth = DateTime(now.year, now.month, 1);
    _selectedDate = DateTime(now.year, now.month, now.day);
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final hp = context.read<HabitProvider>();
      await hp.loadGoals(viewedMonth: _viewMonth);
      if (!mounted) return;
      setState(() {
        _initialLoadDone = true;
        if (hp.goals.isNotEmpty && _selectedGoalId == null) {
          _selectedGoalId = hp.goals.first.id;
        }
      });
    });
  }

  bool get _isCurrentMonth {
    final now = DateTime.now();
    return _viewMonth.year == now.year && _viewMonth.month == now.month;
  }

  bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  DateTime get _today {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  DateTime _defaultSelectedDate(DateTime month) {
    final now = DateTime.now();
    if (month.year == now.year && month.month == now.month) {
      return DateTime(now.year, now.month, now.day);
    }
    return DateTime(month.year, month.month, 1);
  }

  Future<void> _changeMonth(int delta) async {
    if (_monthLoading) return;
    final next = DateTime(_viewMonth.year, _viewMonth.month + delta, 1);
    final now = DateTime.now();
    final currentMonth = DateTime(now.year, now.month, 1);
    if (next.isAfter(currentMonth)) return;
    final hp = context.read<HabitProvider>();
    setState(() => _monthLoading = true);
    await hp.loadAllRecordsForMonth(
      DateTime(next.year, next.month, 1),
      DateTime(next.year, next.month + 1, 0),
    );
    if (mounted) {
      setState(() {
        _viewMonth = next;
        _selectedDate = _defaultSelectedDate(next);
        _monthLoading = false;
      });
    }
  }

  void _onCalendarSwipeEnd(DragEndDetails details) {
    final dx = _swipeDx;
    _swipeDx = 0;
    final velocity = details.primaryVelocity ?? 0;
    if (dx <= -40 || velocity <= -400) {
      _changeMonth(1);
    } else if (dx >= 40 || velocity >= 400) {
      _changeMonth(-1);
    }
  }

  Future<void> _backToCurrentMonth() async {
    if (_monthLoading) return;
    final now = DateTime.now();
    final cur = DateTime(now.year, now.month, 1);
    final hp = context.read<HabitProvider>();
    setState(() => _monthLoading = true);
    await hp.loadAllRecordsForMonth(
      DateTime(cur.year, cur.month, 1),
      DateTime(cur.year, cur.month + 1, 0),
    );
    if (mounted) {
      setState(() {
        _viewMonth = cur;
        _selectedDate = _defaultSelectedDate(cur);
        _monthLoading = false;
      });
    }
  }

  Future<void> _addHabit() async {
    final hp = context.read<HabitProvider>();
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const AddHabitScreen()),
    );
    if (!mounted) return;
    await hp.loadGoals(viewedMonth: _viewMonth);
    if (mounted && hp.goals.isNotEmpty) {
      setState(() {
        if (_selectedGoalId == null ||
            !hp.goals.any((g) => g.id == _selectedGoalId)) {
          _selectedGoalId = hp.goals.first.id;
        }
      });
    }
  }

  Future<void> _editHabit(HabitGoal goal) async {
    final hp = context.read<HabitProvider>();
    final deleted = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => AddHabitScreen(goal: goal)),
    );
    if (!mounted) return;
    await hp.loadGoals(viewedMonth: _viewMonth);
    if (!mounted) return;
    setState(() {
      if (deleted == true ||
          (_selectedGoalId != null &&
              !hp.goals.any((g) => g.id == _selectedGoalId))) {
        _selectedGoalId = hp.goals.isNotEmpty ? hp.goals.first.id : null;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final hp = context.watch<HabitProvider>();
    final goals = hp.goals.where((g) => g.id != null).toList();
    HabitGoal? selected;
    for (final g in goals) {
      if (g.id == _selectedGoalId) {
        selected = g;
        break;
      }
    }
    selected ??= goals.isNotEmpty ? goals.first : null;

    return AppPage(
      child: Column(
        children: [
          AppHeader(
            title: '打卡',
            actions: [
              AppGhostPill(label: '＋ 新习惯', onTap: _addHabit),
            ],
          ),
          Expanded(
            child: (!_initialLoadDone && hp.isLoading)
                ? const Center(child: CircularProgressIndicator())
                : goals.isEmpty
                    ? _buildEmpty(context)
                    : ListView(
                        controller: _scrollController,
                        padding: const EdgeInsets.only(bottom: 128),
                        children: [
                          if (selected != null)
                            _buildCalendarCard(context, hp, selected),
                          const SizedBox(height: 16),
                          AppSectionLabel(
                            _sameDay(_selectedDate, _today)
                                ? '今日习惯'
                                : '${_selectedDate.month}月${_selectedDate.day}日 ${_weekday(_selectedDate)} 打卡',
                            padding: const EdgeInsets.fromLTRB(22, 0, 22, 8),
                          ),
                          _buildTodayList(context, hp, goals, selected),
                        ],
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmpty(BuildContext context) {
    final t = context.tokens;
    return Center(
      child: Padding(
        padding: const EdgeInsets.only(bottom: 90),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppIcon(AppIcons.navCheck, size: 54, color: t.ink3),
            const SizedBox(height: 14),
            Text('还没有打卡目标', style: TextStyle(fontSize: 14, color: t.ink2)),
            const SizedBox(height: 16),
            GestureDetector(
              onTap: _addHabit,
              child: Container(
                height: 40,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: t.fabColors.length >= 2
                        ? t.fabColors
                        : [t.primary, t.deep],
                  ),
                  borderRadius: BorderRadius.circular(999),
                  boxShadow: t.fabShadow,
                ),
                child: Text(
                  '新建打卡目标',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: t.onPrimary,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTodayList(
    BuildContext context,
    HabitProvider hp,
    List<HabitGoal> goals,
    HabitGoal? selected,
  ) {
    final t = context.tokens;
    final date = _selectedDate;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: AppCard(
        radius: 20,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Column(
          children: [
            for (var i = 0; i < goals.length; i++) ...[
              if (i > 0) Divider(height: 1, thickness: 1, color: t.line2),
              _buildTodayRow(context, hp, goals[i], selected, date),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildTodayRow(
    BuildContext context,
    HabitProvider hp,
    HabitGoal goal,
    HabitGoal? selected,
    DateTime date,
  ) {
    final t = context.tokens;
    final isSelected = selected != null && selected.id == goal.id;
    final completed = hp.isCompleted(goal.id!, date);
    final monthCount = _checkedDaysInMonth(hp, goal, _viewMonth);
    final monthLabel = _isCurrentMonth ? '本月' : '${_viewMonth.month}月';

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _selectGoal(goal.id),
      onLongPress: () => _editHabit(goal),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 9),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: isSelected ? t.primary : t.soft,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Center(
                child: AppIcon(
                  AppIcons.habitIconName(goal.icon),
                  size: 19,
                  color: isSelected ? t.onPrimary : t.primary,
                ),
              ),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    goal.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: t.ink,
                    ),
                  ),
                  const SizedBox(height: 1.5),
                  Text(
                    '${_frequencyLabel(goal)} · $monthLabel已打卡 $monthCount 天',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 11, color: t.ink3),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => hp.toggleHabit(goal.id!, date),
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: completed ? t.primary : Colors.transparent,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: completed ? t.primary : t.line,
                      width: 1.8,
                    ),
                    boxShadow: completed
                        ? [
                            BoxShadow(
                              color: t.primary.withValues(alpha: 0.25),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ]
                        : null,
                  ),
                  child: Center(
                    child: AppIcon(
                      AppIcons.navCheck,
                      size: 17,
                      color: completed ? t.onPrimary : t.ink3.withValues(alpha: 0.5),
                      strokeWidth: 2.3,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCalendarCard(
    BuildContext context,
    HabitProvider hp,
    HabitGoal goal,
  ) {
    final t = context.tokens;
    final now = _today;
    final isCurrent = _isCurrentMonth;
    final checkedCount = _checkedDaysInMonth(hp, goal, _viewMonth);
    final monthLabel = isCurrent ? '本月' : '${_viewMonth.month}月';

    return Padding(
      key: _calendarKey,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onHorizontalDragStart: (_) => _swipeDx = 0,
        onHorizontalDragUpdate: (details) => _swipeDx += details.delta.dx,
        onHorizontalDragEnd: _onCalendarSwipeEnd,
        onHorizontalDragCancel: () => _swipeDx = 0,
        child: AppCard(
          radius: 22,
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(2, 0, 0, 10),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: t.soft,
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: Center(
                        child: AppIcon(
                          AppIcons.habitIconName(goal.icon),
                          size: 20,
                          color: t.primary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            goal.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.2,
                              color: t.ink,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${_frequencyLabel(goal)} · $monthLabel已打卡 $checkedCount 天',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w500,
                              color: t.ink3,
                            ),
                          ),
                        ],
                      ),
                    ),
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => _editHabit(goal),
                      child: Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: t.surface2,
                          shape: BoxShape.circle,
                          border: Border.all(color: t.line2),
                        ),
                        child: Center(
                          child: AppIcon(AppIcons.pen, size: 15, color: t.ink2),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Divider(height: 1, thickness: 1, color: t.line2),
              const SizedBox(height: 8),
              _buildMonthNav(context, isCurrent),
              const SizedBox(height: 8),
              Row(
                children: ['一', '二', '三', '四', '五', '六', '日']
                    .map((w) => Expanded(
                          child: Center(
                            child: Text(
                              w,
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: t.ink3,
                              ),
                            ),
                          ),
                        ))
                    .toList(),
              ),
              const SizedBox(height: 4),
              AnimatedOpacity(
                opacity: _monthLoading ? 0.45 : 1,
                duration: const Duration(milliseconds: 150),
                child: Column(
                  children: _buildCalendarRows(context, hp, goal, now),
                ),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMonthNav(BuildContext context, bool isCurrent) {
    final t = context.tokens;
    return Row(
      children: [
        _mnav(context, AppIcons.chevLeft, () => _changeMonth(-1)),
        Expanded(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                '${_viewMonth.year}年${_viewMonth.month}月',
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                  fontFeatures: const [FontFeature.tabularFigures()],
                  color: t.ink,
                ),
              ),
              if (!isCurrent) ...[
                const SizedBox(width: 7),
                GestureDetector(
                  onTap: _backToCurrentMonth,
                  child: Container(
                    height: 24,
                    padding: const EdgeInsets.symmetric(horizontal: 9),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: t.soft,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '回本月',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: t.primary,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        _mnav(
          context,
          AppIcons.chevRight,
          isCurrent ? null : () => _changeMonth(1),
        ),
      ],
    );
  }

  Widget _mnav(BuildContext context, String icon, VoidCallback? onTap) {
    final t = context.tokens;
    final enabled = onTap != null;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Opacity(
        opacity: enabled ? 1 : 0.35,
        child: Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            color: t.surface2,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Center(
            child: AppIcon(icon, size: 14, color: t.ink2, strokeWidth: 2.1),
          ),
        ),
      ),
    );
  }

  int _checkedDaysInMonth(HabitProvider hp, HabitGoal goal, DateTime month) {
    final prefix =
        '${month.year.toString().padLeft(4, '0')}-${month.month.toString().padLeft(2, '0')}-';
    final records = hp.getRecords(goal.id!);
    return records
        .where((r) => r.isCompleted == 1 && r.date.startsWith(prefix))
        .length;
  }

  List<Widget> _buildCalendarRows(
    BuildContext context,
    HabitProvider hp,
    HabitGoal goal,
    DateTime today,
  ) {
    final year = _viewMonth.year;
    final month = _viewMonth.month;
    final firstDay = DateTime(year, month, 1);
    final daysInMonth = DateTime(year, month + 1, 0).day;
    final leading = firstDay.weekday - 1;
    final totalCells = ((leading + daysInMonth + 6) ~/ 7) * 7;
    final rows = <Widget>[];
    for (var row = 0; row < totalCells ~/ 7; row++) {
      final cells = <Widget>[];
      for (var col = 0; col < 7; col++) {
        final index = row * 7 + col;
        final dayNum = index - leading + 1;
        if (dayNum < 1 || dayNum > daysInMonth) {
          cells.add(
            const Expanded(child: SizedBox(height: 48)),
          );
        } else {
          final date = DateTime(year, month, dayNum);
          cells.add(_buildDayCell(context, hp, goal, date, today));
        }
      }
      rows.add(Row(children: cells));
    }
    return rows;
  }

  Widget _buildDayCell(
    BuildContext context,
    HabitProvider hp,
    HabitGoal goal,
    DateTime date,
    DateTime today,
  ) {
    final t = context.tokens;
    final scheduled = hp.shouldShowOnDate(goal, date);
    final completed = hp.isCompleted(goal.id!, date);
    final isToday = _sameDay(date, today);
    final isFuture = date.isAfter(today);
    final isSelected = _sameDay(date, _selectedDate);

    final Color numColor;
    if (completed) {
      numColor = t.onPrimary;
    } else if (isFuture) {
      numColor = t.ink3.withValues(alpha: 0.38);
    } else if (isToday) {
      numColor = t.primary;
    } else if (scheduled) {
      numColor = t.ink2;
    } else {
      numColor = t.ink3.withValues(alpha: 0.5);
    }

    Widget inner;
    if (completed) {
      inner = Container(
        width: 38,
        height: 38,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: t.primary,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: t.primary.withValues(alpha: 0.22),
              blurRadius: 9,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Text(
          '${date.day}',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            fontFeatures: const [FontFeature.tabularFigures()],
            color: numColor,
          ),
        ),
      );
    } else {
      inner = Container(
        width: 38,
        height: 38,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          color: isToday && !isSelected ? t.surface : Colors.transparent,
          border: isToday && !isSelected
              ? Border.all(color: t.primary, width: 1.7)
              : null,
        ),
        child: Text(
          '${date.day}',
          style: TextStyle(
            fontSize: 14,
            fontWeight: isToday ? FontWeight.w800 : FontWeight.w600,
            fontFeatures: const [FontFeature.tabularFigures()],
            color: numColor,
          ),
        ),
      );
    }

    return Expanded(
      child: SizedBox(
        height: 48,
        child: Center(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: isFuture ? null : () => setState(() => _selectedDate = date),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              width: 44,
              height: 44,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(13),
                color: isSelected && !completed
                    ? t.soft
                    : (isSelected && completed
                        ? t.primary.withValues(alpha: 0.12)
                        : Colors.transparent),
                border: isSelected
                    ? Border.all(color: t.primary, width: 1.7)
                    : null,
              ),
              child: Center(child: inner),
            ),
          ),
        ),
      ),
    );
  }

  String _weekday(DateTime d) {
    const names = ['周一', '周二', '周三', '周四', '周五', '周六', '周日'];
    return names[d.weekday - 1];
  }

  String _frequencyLabel(HabitGoal goal) {
    switch (goal.frequency) {
      case 'weekdays':
        return '工作日';
      case 'weekly':
        return '每周';
      case 'custom':
        final days = (goal.targetDays ?? '')
            .split(',')
            .map((e) => int.tryParse(e))
            .whereType<int>()
            .toList();
        if (days.isEmpty) return '自定义星期';
        const names = ['', '一', '二', '三', '四', '五', '六', '日'];
        return '每周${days.map((d) => names[d]).join('')}';
      case 'interval':
        return '每 ${goal.customIntervalDays ?? 2} 天';
      case 'daily':
      default:
        return '每天';
    }
  }
}
