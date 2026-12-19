import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../constants/app_tokens.dart';
import '../../constants/icons.dart';
import '../../models/schedule.dart';
import '../../providers/schedule_provider.dart';
import '../../utils/holiday_service.dart';
import '../../widgets/app_icon.dart';
import '../../widgets/app_ui.dart';
import 'add_schedule_screen.dart';

class ScheduleScreen extends StatefulWidget {
  const ScheduleScreen({super.key});

  @override
  State<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends State<ScheduleScreen> {
  late DateTime _focusedMonth;
  late DateTime _selectedDay;
  double _swipeDx = 0;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _focusedMonth = DateTime(now.year, now.month, 1);
    _selectedDay = DateTime(now.year, now.month, now.day);
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      try {
        await HolidayService().ensureInitialized();
        HolidayService().tryRefreshOnline();
      } catch (_) {}
      if (mounted) setState(() {});
      _loadMonth(_focusedMonth);
    });
  }

  void _loadMonth(DateTime month) {
    final first = DateTime(month.year, month.month, 1);
    final last = DateTime(month.year, month.month + 1, 0);
    context.read<ScheduleProvider>().loadSchedules(
          DateTime(first.year, first.month - 1, 1),
          DateTime(last.year, last.month + 1, 0),
        );
  }

  Future<void> _reload() async {
    final first = DateTime(_focusedMonth.year, _focusedMonth.month, 1);
    final last = DateTime(_focusedMonth.year, _focusedMonth.month + 1, 0);
    await context.read<ScheduleProvider>().loadSchedules(
          DateTime(first.year, first.month - 1, 1),
          DateTime(last.year, last.month + 1, 0),
        );
  }

  void _changeMonth(int delta) {
    final next = DateTime(_focusedMonth.year, _focusedMonth.month + delta, 1);
    setState(() {
      _focusedMonth = next;
      final now = DateTime.now();
      if (next.year == now.year && next.month == now.month) {
        _selectedDay = DateTime(now.year, now.month, now.day);
      } else {
        _selectedDay = next;
      }
    });
    _loadMonth(next);
  }

  void _goToday() {
    final now = DateTime.now();
    setState(() {
      _focusedMonth = DateTime(now.year, now.month, 1);
      _selectedDay = DateTime(now.year, now.month, now.day);
    });
    _loadMonth(_focusedMonth);
  }

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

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

  @override
  Widget build(BuildContext context) {
    final sp = context.watch<ScheduleProvider>();
    return AppPage(
      child: Column(
        children: [
          AppHeader(
            title: '日程',
            actions: [
              AppGhostPill(label: '今天', onTap: _goToday),
              AppIconBtn(
                icon: AppIcons.searchIcon,
                onTap: () => _showScheduleSearch(context, sp),
              ),
            ],
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.only(bottom: 128),
              children: [
                _buildCalendarCard(context, sp),
                _buildSelectedHeader(context, sp),
                ..._buildAgenda(context, sp),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCalendarCard(BuildContext context, ScheduleProvider sp) {
    final t = context.tokens;
    final year = _focusedMonth.year;
    final month = _focusedMonth.month;
    final firstDay = DateTime(year, month, 1);
    final daysInMonth = DateTime(year, month + 1, 0).day;
    final leading = firstDay.weekday - 1;
    final totalCells = ((leading + daysInMonth + 6) ~/ 7) * 7;
    final weekCount = totalCells ~/ 7;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onHorizontalDragStart: (_) => _swipeDx = 0,
        onHorizontalDragUpdate: (details) => _swipeDx += details.delta.dx,
        onHorizontalDragEnd: _onCalendarSwipeEnd,
        onHorizontalDragCancel: () => _swipeDx = 0,
        child: AppCard(
          radius: 22,
          padding: const EdgeInsets.fromLTRB(10, 14, 10, 10),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: _showYearMonthPicker,
                      child: Text(
                        '$year年$month月',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.2,
                          color: t.ink,
                        ),
                      ),
                    ),
                    const Spacer(),
                    Row(
                      children: [
                        _navBtn(context, AppIcons.chevLeft, () => _changeMonth(-1)),
                        const SizedBox(width: 4),
                        _navBtn(context, AppIcons.chevRight, () => _changeMonth(1)),
                      ],
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 5),
                child: Row(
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
              ),
              for (var w = 0; w < weekCount; w++) ...[
                if (w > 0) Divider(height: 1, thickness: 1, color: t.line2),
                _buildWeek(context, sp, firstDay, leading, month, year, w),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _navBtn(BuildContext context, String icon, VoidCallback onTap) {
    final t = context.tokens;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        width: 28,
        height: 28,
        decoration: BoxDecoration(
          color: t.surface2,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Center(child: AppIcon(icon, size: 14, color: t.ink2, strokeWidth: 2.1)),
      ),
    );
  }

  Widget _buildWeek(
    BuildContext context,
    ScheduleProvider sp,
    DateTime firstDay,
    int leading,
    int month,
    int year,
    int weekIndex,
  ) {
    final weekStart = DateTime(year, month, 1 - leading + weekIndex * 7);
    final weekDays = List.generate(7, (i) => weekStart.add(Duration(days: i)));
    final monthSchedules = sp.schedules;
    final multiDay = sp.getMultiDaySchedulesForWeek(weekDays);

    // 计算跨天横条占位（多行避让）
    final bars = <_BarInfo>[];
    for (final s in multiDay) {
      final start = _parseDate(s.startTime);
      final end = s.endTime != null && s.endTime!.isNotEmpty ? _parseDate(s.endTime!) : start;
      if (start == null || end == null) continue;
      final rangeStart = start.isBefore(weekStart) ? weekStart : start;
      final weekEnd = weekDays.last;
      final rangeEnd = end.isAfter(weekEnd) ? weekEnd : end;
      final startCol = rangeStart.difference(weekStart).inDays;
      final endCol = rangeEnd.difference(weekStart).inDays;
      bars.add(_BarInfo(
        schedule: s,
        startCol: startCol.clamp(0, 6),
        endCol: endCol.clamp(0, 6),
        continuesLeft: start.isBefore(weekStart),
        continuesRight: end.isAfter(weekEnd),
      ));
    }
    bars.sort((a, b) => a.startCol.compareTo(b.startCol));
    final lanes = <List<_BarInfo>>[];
    for (final bar in bars) {
      var placed = false;
      for (final lane in lanes) {
        if (bar.startCol > lane.last.endCol) {
          lane.add(bar);
          placed = true;
          break;
        }
      }
      if (!placed) lanes.add([bar]);
    }

    return Padding(
      padding: EdgeInsets.only(top: weekIndex == 0 ? 0 : 6, bottom: 6),
      child: Column(
        children: [
          Row(
            children: List.generate(7, (i) {
              final day = weekDays[i];
              final inMonth = day.month == month && day.year == year;
              return Expanded(
                child: _buildDayCell(context, sp, day, inMonth, monthSchedules),
              );
            }),
          ),
          if (lanes.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 3),
              child: SizedBox(
                height: lanes.length * 24.0,
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final w = constraints.maxWidth / 7;
                    return Stack(
                      children: [
                        for (var l = 0; l < lanes.length; l++)
                          for (final bar in lanes[l])
                            Positioned(
                              top: l * 24.0,
                              height: 24,
                              left: bar.startCol * w + (bar.continuesLeft ? 0 : 2),
                              width: (bar.endCol - bar.startCol + 1) * w -
                                  (bar.continuesLeft ? 0 : 2) -
                                  (bar.continuesRight ? 0 : 2),
                              child: _buildMultiBar(context, bar, sp),
                            ),
                      ],
                    );
                  },
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildMultiBar(BuildContext context, _BarInfo bar, ScheduleProvider sp) {
    final t = context.tokens;
    final accent = _scheduleAccent(context, bar.schedule);
    final fg = accent.computeLuminance() > 0.62 ? t.ink : t.onPrimary;
    final radius = BorderRadius.horizontal(
      left: bar.continuesLeft ? Radius.zero : const Radius.circular(7),
      right: bar.continuesRight ? Radius.zero : const Radius.circular(7),
    );
    return GestureDetector(
      onTap: () => _openEdit(bar.schedule),
      child: Container(
        decoration: BoxDecoration(
          color: accent,
          borderRadius: radius,
          boxShadow: [
            BoxShadow(
              color: accent.withValues(alpha: 0.2),
              blurRadius: 12,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Row(
          children: [
            Expanded(
              child: Text(
                bar.schedule.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.1,
                  color: fg,
                ),
              ),
            ),
            if (bar.continuesRight)
              Text(
                '›',
                style: TextStyle(fontSize: 15, height: 1, color: fg),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildDayCell(
    BuildContext context,
    ScheduleProvider sp,
    DateTime day,
    bool inMonth,
    List<Schedule> monthSchedules,
  ) {
    final t = context.tokens;
    final isWeekend = day.weekday == DateTime.saturday || day.weekday == DateTime.sunday;
    final holiday = HolidayService().getHolidayInfo(day);
    final isHoliday = holiday.isHoliday;
    final isSelected = _isSameDay(day, _selectedDay);
    final singleDaySchedules = monthSchedules.where((s) {
      if (sp.isMultiDay(s)) return false;
      final d = _parseDate(s.startTime);
      return d != null && _isSameDay(d, day);
    }).toList();

    Color color;
    double opacity = 1;
    if (isSelected) {
      color = t.onPrimary;
    } else if (!inMonth) {
      color = (isWeekend || isHoliday) ? t.primary : t.ink3;
      opacity = (isWeekend || isHoliday) ? 0.55 : 0.45;
    } else {
      color = (isWeekend || isHoliday) ? t.primary : t.ink;
    }

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        setState(() {
          _selectedDay = day;
          if (!inMonth) {
            _focusedMonth = DateTime(day.year, day.month, 1);
          }
        });
        if (!inMonth) _loadMonth(_focusedMonth);
      },
      child: SizedBox(
        height: 40,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Container(
              width: 36,
              height: 36,
              alignment: Alignment.center,
              decoration: isSelected
                  ? BoxDecoration(
                      color: t.primary,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: t.primary.withValues(alpha: 0.3),
                          blurRadius: 12,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    )
                  : null,
              child: Opacity(
                opacity: opacity,
                child: Text(
                  '${day.day}',
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: (isSelected || (isHoliday && inMonth))
                        ? FontWeight.w800
                        : FontWeight.w600,
                    fontFeatures: const [FontFeature.tabularFigures()],
                    color: color,
                  ),
                ),
              ),
            ),
            if (singleDaySchedules.isNotEmpty)
              Positioned(
                bottom: 1,
                child: Container(
                  width: 5,
                  height: 5,
                  decoration: BoxDecoration(
                    color: _scheduleAccent(context, singleDaySchedules.first),
                    shape: BoxShape.circle,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildSelectedHeader(BuildContext context, ScheduleProvider sp) {
    final t = context.tokens;
    final list = sp.getSchedulesByDate(_selectedDay);
    const weekdays = ['周一', '周二', '周三', '周四', '周五', '周六', '周日'];
    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 0, 22, 8),
      child: Row(
        children: [
          Text(
            '${_selectedDay.month}月${_selectedDay.day}日 ${weekdays[_selectedDay.weekday - 1]}',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: t.ink),
          ),
          const Spacer(),
          Text(
            '${list.length} 项日程',
            style: TextStyle(fontSize: 11.5, color: t.ink3),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildAgenda(BuildContext context, ScheduleProvider sp) {
    final t = context.tokens;
    final list = sp.getSchedulesByDate(_selectedDay);
    if (list.isEmpty) {
      return [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 36),
          child: Center(
            child: Column(
              children: [
                AppIcon(AppIcons.navCal, size: 42, color: t.ink3),
                const SizedBox(height: 10),
                Text('这一天没有日程', style: TextStyle(fontSize: 13, color: t.ink2)),
              ],
            ),
          ),
        ),
      ];
    }
    return [
      for (final s in list)
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: _buildAgendaItem(context, s, sp),
        ),
    ];
  }

  Widget _buildAgendaItem(BuildContext context, Schedule s, ScheduleProvider sp) {
    final t = context.tokens;
    final accent = _scheduleAccent(context, s);
    final isMulti = sp.isMultiDay(s);
    final isAllDay = s.isAllDay == 1 || isMulti;
    final start = DateTime.tryParse(s.startTime);
    final end = (s.endTime != null && s.endTime!.isNotEmpty)
        ? DateTime.tryParse(s.endTime!)
        : null;
    final multiStart = isMulti ? _parseDate(s.startTime) : null;
    final multiEnd = isMulti ? _parseDate(s.endTime!) : null;
    int totalDays = 1;
    int currentDay = 1;
    if (isMulti && multiStart != null && multiEnd != null) {
      totalDays = multiEnd.difference(multiStart).inDays + 1;
      currentDay = _selectedDay.difference(multiStart).inDays + 1;
    }

    String leftTop;
    String leftBottom = '';
    if (isAllDay) {
      leftTop = '全天';
      if (isMulti) leftBottom = '共 $totalDays 天';
    } else {
      leftTop = start != null ? _hhmm(start) : '--:--';
      if (end != null) leftBottom = _hhmm(end);
    }

    final desc = s.description?.trim() ?? '';
    final meta = isMulti && multiStart != null && multiEnd != null
        ? '${multiStart.month.toString().padLeft(2, '0')}.${multiStart.day.toString().padLeft(2, '0')} – ${multiEnd.month.toString().padLeft(2, '0')}.${multiEnd.day.toString().padLeft(2, '0')} · 第 $currentDay 天 / 共 $totalDays 天'
        : (desc.isNotEmpty ? desc : '');
    final tagText = isMulti ? '日程' : (isAllDay ? '全天' : '日程');

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 40,
          child: Padding(
            padding: const EdgeInsets.only(top: 11, right: 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  leftTop,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    fontFeatures: const [FontFeature.tabularFigures()],
                    color: t.ink,
                  ),
                ),
                if (leftBottom.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      leftBottom,
                      style: TextStyle(
                        fontSize: 10.5,
                        fontFeatures: const [FontFeature.tabularFigures()],
                        color: t.ink3,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        Expanded(
          child: GestureDetector(
            onTap: () => _openEdit(s),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: AppCard(
                radius: 16,
                padding: EdgeInsets.zero,
                child: IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(width: 3, color: accent),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(13, 9, 13, 9),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      s.title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 14.5,
                                        fontWeight: FontWeight.w700,
                                        color: t.ink,
                                      ),
                                    ),
                                  ),
                                  if (isMulti) ...[
                                    const SizedBox(width: 6),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 6, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: t.soft,
                                        borderRadius: BorderRadius.circular(999),
                                      ),
                                      child: Text(
                                        '跨天',
                                        style: TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w700,
                                          color: t.deep,
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: t.soft,
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      tagText,
                                      style: TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w700,
                                        color: t.deep,
                                      ),
                                    ),
                                  ),
                                  if (!isMulti && desc.isNotEmpty) ...[
                                    const SizedBox(width: 6),
                                    Expanded(
                                      child: Text(
                                        desc,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          color: t.ink3,
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              if (isMulti && desc.isNotEmpty) ...[
                                const SizedBox(height: 4),
                                Text(
                                  desc,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(fontSize: 11.5, color: t.ink3),
                                ),
                              ],
                              if (isMulti)
                                Padding(
                                  padding: const EdgeInsets.only(top: 4),
                                  child: Text(
                                    meta,
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                      color: t.ink3,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Color _scheduleAccent(BuildContext context, Schedule s) {
    final t = context.tokens;
    final raw = s.color;
    if (raw != null && raw.startsWith('#') && raw.length == 7) {
      final parsed = int.tryParse(raw.substring(1), radix: 16);
      if (parsed != null) {
        return Color.fromARGB(255, (parsed >> 16) & 0xFF, (parsed >> 8) & 0xFF, parsed & 0xFF);
      }
    }
    return t.primary;
  }

  DateTime? _parseDate(String? value) {
    if (value == null || value.isEmpty) return null;
    try {
      final dt = DateTime.parse(value);
      return DateTime(dt.year, dt.month, dt.day);
    } catch (_) {
      return null;
    }
  }

  String _hhmm(DateTime dt) =>
      '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';

  Future<void> _openEdit(Schedule schedule) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => AddScheduleScreen(schedule: schedule)),
    );
    if (mounted) await _reload();
  }

  void _showYearMonthPicker() {
    final now = DateTime.now();
    const minYear = 2025;
    final maxYear = now.year + 1;
    int pickYear = _focusedMonth.year.clamp(minYear, maxYear);
    int pickMonth = _focusedMonth.month;
    showDialog<void>(
      context: context,
      barrierColor: kSheetBarrierColor,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) {
          final t = ctx.tokens;
          return Dialog(
            backgroundColor: t.surface,
            surfaceTintColor: Colors.transparent,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Text('选择年月',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: t.ink,
                          )),
                      const Spacer(),
                      _navBtn(ctx, AppIcons.chevLeft, () {
                        if (pickYear > minYear) setLocal(() => pickYear--);
                      }),
                      const SizedBox(width: 8),
                      Text('$pickYear年',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: t.ink,
                          )),
                      const SizedBox(width: 8),
                      _navBtn(ctx, AppIcons.chevRight, () {
                        if (pickYear < maxYear) setLocal(() => pickYear++);
                      }),
                    ],
                  ),
                  const SizedBox(height: 14),
                  GridView.count(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisCount: 4,
                    mainAxisSpacing: 8,
                    crossAxisSpacing: 8,
                    childAspectRatio: 2.1,
                    children: List.generate(12, (i) {
                      final m = i + 1;
                      final on = m == pickMonth;
                      return GestureDetector(
                        onTap: () => setLocal(() => pickMonth = m),
                        child: Container(
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: on ? t.primary : t.surface2,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: on ? t.primary : t.line),
                          ),
                          child: Text(
                            '$m月',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: on ? FontWeight.w800 : FontWeight.w600,
                              color: on ? t.onPrimary : t.ink2,
                            ),
                          ),
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        onPressed: () => Navigator.pop(ctx),
                        child: Text('取消', style: TextStyle(color: t.ink2)),
                      ),
                      TextButton(
                        onPressed: () {
                          Navigator.pop(ctx);
                          final target = DateTime(pickYear, pickMonth, 1);
                          setState(() {
                            _focusedMonth = target;
                            _selectedDay = target;
                          });
                          _loadMonth(target);
                        },
                        child: Text('确定',
                            style: TextStyle(
                                color: t.primary, fontWeight: FontWeight.w700)),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _showScheduleSearch(BuildContext context, ScheduleProvider sp) {
    showAppSheet<void>(
      context: context,
      builder: (sheetCtx) {
        return _ScheduleSearchSheet(
          schedules: sp.schedules,
          onSelect: (s) async {
            Navigator.pop(sheetCtx);
            await _openEdit(s);
          },
        );
      },
    );
  }
}

class _BarInfo {
  final Schedule schedule;
  final int startCol;
  final int endCol;
  final bool continuesLeft;
  final bool continuesRight;

  _BarInfo({
    required this.schedule,
    required this.startCol,
    required this.endCol,
    required this.continuesLeft,
    required this.continuesRight,
  });
}

class _ScheduleSearchSheet extends StatefulWidget {
  final List<Schedule> schedules;
  final ValueChanged<Schedule> onSelect;

  const _ScheduleSearchSheet({required this.schedules, required this.onSelect});

  @override
  State<_ScheduleSearchSheet> createState() => _ScheduleSearchSheetState();
}

class _ScheduleSearchSheetState extends State<_ScheduleSearchSheet> {
  String _keyword = '';

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final matched = widget.schedules.where((s) {
      if (_keyword.trim().isEmpty) return true;
      final k = _keyword.trim().toLowerCase();
      return s.title.toLowerCase().contains(k) ||
          (s.description ?? '').toLowerCase().contains(k);
    }).toList();
    return AppSheet(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('搜索日程',
              style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: t.ink)),
          const SizedBox(height: 12),
          Container(
            height: 40,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: t.surface2,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: t.line),
            ),
            child: Row(
              children: [
                AppIcon(AppIcons.searchIcon, size: 17, color: t.ink3),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    autofocus: true,
                    onChanged: (v) => setState(() => _keyword = v),
                    style: TextStyle(fontSize: 13.5, color: t.ink),
                    decoration: InputDecoration(
                      isDense: true,
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      disabledBorder: InputBorder.none,
                      filled: false,
                      contentPadding: EdgeInsets.zero,
                      hintText: '搜索标题 / 备注',
                      hintStyle: TextStyle(fontSize: 13.5, color: t.ink3),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(context).size.height * 0.45,
            ),
            child: matched.isEmpty
                ? Padding(
                    padding: const EdgeInsets.symmetric(vertical: 28),
                    child: Center(
                      child: Text('当前月份没有匹配的日程',
                          style: TextStyle(fontSize: 13, color: t.ink2)),
                    ),
                  )
                : ListView(
                    shrinkWrap: true,
                    children: [
                      for (final s in matched)
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: t.soft,
                              borderRadius: BorderRadius.circular(11),
                            ),
                            child: Center(
                              child: AppIcon(AppIcons.navCal,
                                  size: 17, color: t.primary),
                            ),
                          ),
                          title: Text(s.title,
                              style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: t.ink)),
                          subtitle: Text(
                            (s.description?.isNotEmpty == true)
                                ? s.description!
                                : s.startTime.replaceFirst('T', ' ').substring(0, 16),
                            style: TextStyle(fontSize: 11.5, color: t.ink3),
                          ),
                          onTap: () => widget.onSelect(s),
                        ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}
