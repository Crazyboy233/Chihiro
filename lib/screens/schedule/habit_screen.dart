import 'dart:math' as math;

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
  int? _selectedGoalId;
  late DateTime _viewMonth;
  bool _initialLoadDone = false;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _viewMonth = DateTime(now.year, now.month, 1);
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

  Future<void> _changeMonth(int delta) async {
    final next = DateTime(_viewMonth.year, _viewMonth.month + delta, 1);
    final now = DateTime.now();
    final currentMonth = DateTime(now.year, now.month, 1);
    if (next.isAfter(currentMonth)) return;
    final hp = context.read<HabitProvider>();
    await hp.loadAllRecordsForMonth(
      DateTime(next.year, next.month, 1),
      DateTime(next.year, next.month + 1, 0),
    );
    if (mounted) setState(() => _viewMonth = next);
  }

  Future<void> _backToCurrentMonth() async {
    final now = DateTime.now();
    final cur = DateTime(now.year, now.month, 1);
    final hp = context.read<HabitProvider>();
    await hp.loadAllRecordsForMonth(
      DateTime(cur.year, cur.month, 1),
      DateTime(cur.year, cur.month + 1, 0),
    );
    if (mounted) setState(() => _viewMonth = cur);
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
    final goals = hp.goals;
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
                        padding: const EdgeInsets.only(bottom: 128),
                        children: [
                          _buildChips(context, goals, selected),
                          if (selected != null && selected.id != null)
                            _buildHabitCard(context, hp, selected),
                          if (goals.length > 1)
                            _buildOtherHabits(context, hp, goals, selected),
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

  Widget _buildChips(BuildContext context, List<HabitGoal> goals, HabitGoal? selected) {
    final t = context.tokens;
    return SizedBox(
      height: 46,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(16, 2, 16, 10),
        itemCount: goals.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, i) {
          final g = goals[i];
          final on = selected != null && g.id == selected.id;
          return GestureDetector(
            onTap: () => setState(() => _selectedGoalId = g.id),
            onLongPress: () => _editHabit(g),
            child: Container(
              height: 34,
              padding: const EdgeInsets.symmetric(horizontal: 13),
              decoration: BoxDecoration(
                color: on ? t.primary : (t.isGlass ? t.xbtnBg : t.surface),
                borderRadius: BorderRadius.circular(999),
                border: !on && t.isGlass
                    ? Border.all(color: Colors.white.withValues(alpha: t.isDark ? 0.12 : 0.82))
                    : (!on && t.cardBorder.a > 0 ? Border.all(color: t.cardBorder) : null),
                boxShadow: on
                    ? [
                        BoxShadow(
                          color: t.primary.withValues(alpha: 0.28),
                          blurRadius: 16,
                          offset: const Offset(0, 8),
                        ),
                      ]
                    : (t.isGlass ? t.xbtnShadow : t.shadowCard),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AppIcon(
                    AppIcons.habitIconName(g.icon),
                    size: 15,
                    color: on ? t.onPrimary : t.ink2,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    g.name,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: on ? FontWeight.w800 : FontWeight.w600,
                      color: on ? t.onPrimary : t.ink2,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildHabitCard(BuildContext context, HabitProvider hp, HabitGoal goal) {
    final t = context.tokens;
    final now = DateTime.now();
    final isCurrent = _isCurrentMonth;
    final completedToday = hp.isCompleted(goal.id!, DateTime(now.year, now.month, now.day));
    final checkedCount = _checkedDaysInMonth(hp, goal, _viewMonth);
    final monthLabel = isCurrent ? '本月' : '${_viewMonth.month}月';
    final sub = '${_frequencyLabel(goal)} · $monthLabel已打卡 $checkedCount 天';

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 13),
      child: GestureDetector(
        onLongPress: () => _editHabit(goal),
        child: AppCard(
          radius: 22,
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 13),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(2, 0, 2, 10),
                child: Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: t.soft,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Center(
                        child: AppIcon(
                          AppIcons.habitIconName(goal.icon),
                          size: 21,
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
                              fontSize: 16.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.2,
                              color: t.ink,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            sub,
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
                      onTap: () => _editHabit(goal),
                      behavior: HitTestBehavior.opaque,
                      child: Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: t.soft, width: 2.5),
                        ),
                        child: Center(
                          child: AppIcon(AppIcons.navCheck, size: 17, color: t.primary, strokeWidth: 2.3),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Divider(height: 1, thickness: 1, color: t.line2),
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Column(
                  children: [
                    _buildMiniTop(context, hp, goal),
                    const SizedBox(height: 3),
                    Row(
                      children: ['一', '二', '三', '四', '五', '六', '日']
                          .map((w) => Expanded(
                                child: Center(
                                  child: Text(
                                    w,
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w600,
                                      color: t.ink3,
                                    ),
                                  ),
                                ),
                              ))
                          .toList(),
                    ),
                    const SizedBox(height: 2),
                    ..._buildMiniDays(context, hp, goal, now),
                  ],
                ),
              ),
              Container(
                margin: const EdgeInsets.only(top: 9),
                padding: const EdgeInsets.only(top: 9),
                decoration: BoxDecoration(
                  border: Border(top: BorderSide(color: t.line2)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        isCurrent
                            ? (completedToday ? '今天已打卡' : '今天还没打卡')
                            : '点日期可补卡 / 取消',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: isCurrent ? t.ink2 : t.ink3,
                        ),
                      ),
                    ),
                    _buildCta(context, hp, goal, completedToday, isCurrent),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCta(
    BuildContext context,
    HabitProvider hp,
    HabitGoal goal,
    bool completedToday,
    bool isCurrent,
  ) {
    final t = context.tokens;
    if (!isCurrent) {
      return GestureDetector(
        onTap: _backToCurrentMonth,
        child: Container(
          height: 36,
          padding: const EdgeInsets.symmetric(horizontal: 17),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: t.primary,
            borderRadius: BorderRadius.circular(999),
            boxShadow: [
              BoxShadow(
                color: t.primary.withValues(alpha: 0.3),
                blurRadius: 16,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Text(
            '回到本月',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: t.onPrimary),
          ),
        ),
      );
    }
    return GestureDetector(
      onTap: () {
        final now = DateTime.now();
        hp.toggleHabit(goal.id!, DateTime(now.year, now.month, now.day));
      },
      child: Container(
        height: 36,
        padding: const EdgeInsets.symmetric(horizontal: 17),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: completedToday ? t.soft : t.primary,
          borderRadius: BorderRadius.circular(999),
          boxShadow: completedToday
              ? null
              : [
                  BoxShadow(
                    color: t.primary.withValues(alpha: 0.3),
                    blurRadius: 16,
                    offset: const Offset(0, 8),
                  ),
                ],
        ),
        child: Text(
          completedToday ? '今日已打卡' : '今日打卡',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: completedToday ? t.primary : t.onPrimary,
          ),
        ),
      ),
    );
  }

  Widget _buildMiniTop(BuildContext context, HabitProvider hp, HabitGoal goal) {
    final t = context.tokens;
    final canNext = !_isCurrentMonth;
    return Row(
      children: [
        _mnav(context, AppIcons.chevLeft, true, () => _changeMonth(-1)),
        Expanded(
          child: Text(
            '${_viewMonth.year}年${_viewMonth.month}月',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              fontFeatures: const [FontFeature.tabularFigures()],
              color: t.ink,
            ),
          ),
        ),
        _mnav(context, AppIcons.chevRight, canNext,
            canNext ? () => _changeMonth(1) : null),
      ],
    );
  }

  Widget _mnav(BuildContext context, String icon, bool enabled, VoidCallback? onTap) {
    final t = context.tokens;
    return GestureDetector(
      onTap: enabled ? onTap : null,
      behavior: HitTestBehavior.opaque,
      child: Opacity(
        opacity: enabled ? 1 : 0.35,
        child: Container(
          width: 26,
          height: 26,
          decoration: BoxDecoration(
            color: t.surface2,
            borderRadius: BorderRadius.circular(9),
          ),
          child: Center(child: AppIcon(icon, size: 13, color: t.ink2, strokeWidth: 2.1)),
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

  List<Widget> _buildMiniDays(
    BuildContext context,
    HabitProvider hp,
    HabitGoal goal,
    DateTime now,
  ) {
    final year = _viewMonth.year;
    final month = _viewMonth.month;
    final firstDay = DateTime(year, month, 1);
    final daysInMonth = DateTime(year, month + 1, 0).day;
    final leading = firstDay.weekday - 1;
    final totalCells = ((leading + daysInMonth + 6) ~/ 7) * 7;
    final today = DateTime(now.year, now.month, now.day);
    final isCurrent = _isCurrentMonth;
    final rows = <Widget>[];
    for (var row = 0; row < totalCells ~/ 7; row++) {
      final cells = <Widget>[];
      for (var col = 0; col < 7; col++) {
        final index = row * 7 + col;
        final dayNum = index - leading + 1;
        final date = DateTime(year, month, dayNum);
        final inMonth = date.month == month && date.year == year;
        cells.add(
          Expanded(
            child: SizedBox(
              height: 34,
              child: Center(
                child: _buildDayCircle(context, hp, goal, date, inMonth, today, isCurrent),
              ),
            ),
          ),
        );
      }
      rows.add(Row(children: cells));
    }
    return rows;
  }

  Widget _buildDayCircle(
    BuildContext context,
    HabitProvider hp,
    HabitGoal goal,
    DateTime date,
    bool inMonth,
    DateTime today,
    bool isCurrent,
  ) {
    final t = context.tokens;
    final checked = inMonth && hp.isCompleted(goal.id!, date);
    final isToday = inMonth && _sameDay(date, today);
    final isFuture = date.isAfter(today);

    if (!inMonth) {
      return Container(
        width: 29,
        height: 29,
        alignment: Alignment.center,
        decoration: const BoxDecoration(shape: BoxShape.circle),
        child: Text(
          '${date.day}',
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            fontFeatures: const [FontFeature.tabularFigures()],
            color: t.ink3.withValues(alpha: isCurrent ? 0.35 : 0.35),
          ),
        ),
      );
    }

    if (checked) {
      return GestureDetector(
        onTap: () => hp.toggleHabit(goal.id!, date),
        child: Container(
          width: 29,
          height: 29,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: t.primary,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: t.primary.withValues(alpha: 0.24),
                blurRadius: 9,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Text(
            '${date.day}',
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              fontFeatures: const [FontFeature.tabularFigures()],
              color: t.onPrimary,
            ),
          ),
        ),
      );
    }

    if (isCurrent) {
      if (isToday) {
        return GestureDetector(
          onTap: () => hp.toggleHabit(goal.id!, date),
          child: Container(
            width: 29,
            height: 29,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: t.surface,
              shape: BoxShape.circle,
              border: Border.all(color: t.primary, width: 2),
            ),
            child: Text(
              '${date.day}',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w800,
                fontFeatures: const [FontFeature.tabularFigures()],
                color: t.primary,
              ),
            ),
          ),
        );
      }
      if (isFuture) {
        return Container(
          width: 29,
          height: 29,
          alignment: Alignment.center,
          child: Text(
            '${date.day}',
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              fontFeatures: const [FontFeature.tabularFigures()],
              color: t.ink3.withValues(alpha: 0.55),
            ),
          ),
        );
      }
      // 过去未打卡：可点击补卡（虚线框弱提示 / 普通样式）
      return GestureDetector(
        onTap: () => hp.toggleHabit(goal.id!, date),
        child: Container(
          width: 29,
          height: 29,
          alignment: Alignment.center,
          child: Text(
            '${date.day}',
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              fontFeatures: const [FontFeature.tabularFigures()],
              color: t.ink2,
            ),
          ),
        ),
      );
    }

    // 历史月：未打卡虚线框可点补卡 / 取消
    return GestureDetector(
      onTap: () => hp.toggleHabit(goal.id!, date),
      child: SizedBox(
        width: 29,
        height: 29,
        child: CustomPaint(
          painter: _DashedCirclePainter(color: t.line),
          child: Center(
            child: Text(
              '${date.day}',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                fontFeatures: const [FontFeature.tabularFigures()],
                color: t.ink2,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildOtherHabits(
    BuildContext context,
    HabitProvider hp,
    List<HabitGoal> goals,
    HabitGoal? selected,
  ) {
    final t = context.tokens;
    final others = goals.where((g) => selected == null || g.id != selected.id).toList();
    if (others.isEmpty) return const SizedBox.shrink();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(22, 0, 22, 7),
          child: Row(
            children: [
              Text(
                '其他习惯',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: t.ink),
              ),
              const Spacer(),
              Text(
                '${others.length} 个',
                style: TextStyle(fontSize: 11.5, color: t.ink3),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: AppCard(
            radius: 20,
            padding: const EdgeInsets.symmetric(horizontal: 13),
            child: Column(
              children: [
                for (var i = 0; i < others.length; i++) ...[
                  if (i > 0) Divider(height: 1, thickness: 1, color: t.line2),
                  _buildOtherRow(context, hp, others[i], today),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildOtherRow(
    BuildContext context,
    HabitProvider hp,
    HabitGoal goal,
    DateTime today,
  ) {
    final t = context.tokens;
    final completed = hp.isCompleted(goal.id!, today);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => setState(() => _selectedGoalId = goal.id),
      onLongPress: () => _editHabit(goal),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 9),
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
                child: AppIcon(AppIcons.habitIconName(goal.icon), size: 18, color: t.primary),
              ),
            ),
            const SizedBox(width: 10),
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
                  const SizedBox(height: 1),
                  Text(
                    '${_frequencyLabel(goal)} · ${completed ? '今日已打卡' : '今日待打卡'}',
                    style: TextStyle(fontSize: 11, color: t.ink3),
                  ),
                ],
              ),
            ),
            completed
                ? Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(color: t.primary, shape: BoxShape.circle),
                    child: Center(
                      child: AppIcon(AppIcons.navCheck, size: 15, color: t.onPrimary, strokeWidth: 2.4),
                    ),
                  )
                : Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: t.line, width: 2),
                    ),
                  ),
          ],
        ),
      ),
    );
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

class _DashedCirclePainter extends CustomPainter {
  final Color color;

  _DashedCirclePainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round;
    final rect = Rect.fromLTWH(1, 1, size.width - 2, size.height - 2);
    const segments = 14;
    const gap = 0.045;
    final step = (2 * math.pi) / segments;
    for (var i = 0; i < segments; i++) {
      canvas.drawArc(rect, i * step, step - gap, false, paint);
    }
  }

  @override
  bool shouldRepaint(_DashedCirclePainter oldDelegate) => oldDelegate.color != color;
}
