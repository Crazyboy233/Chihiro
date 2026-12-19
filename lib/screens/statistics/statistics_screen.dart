import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../constants/app_tokens.dart';
import '../../constants/icons.dart';
import '../../models/category.dart';
import '../../models/transaction.dart';
import '../../providers/category_provider.dart';
import '../../providers/transaction_provider.dart';
import '../../utils/date_utils.dart' as qx;
import '../../utils/number_utils.dart';
import '../../widgets/app_icon.dart';
import '../../widgets/app_ui.dart';
import '../../widgets/transaction_widgets.dart';
import 'category_detail_screen.dart';

class StatisticsScreen extends StatefulWidget {
  const StatisticsScreen({super.key});

  @override
  State<StatisticsScreen> createState() => _StatisticsScreenState();
}

class _StatisticsScreenState extends State<StatisticsScreen> {
  String _type = 'expense';

  @override
  Widget build(BuildContext context) {
    final tp = context.watch<TransactionProvider>();
    final cp = context.watch<CategoryProvider>();
    final summary = tp.summary;
    final total = _type == 'income' ? (summary['income'] ?? 0) : (summary['expense'] ?? 0);

    return AppPage(
      child: Column(
        children: [
          AppHeader(
            title: '统计',
            actions: [
              PillSegmented(
                options: const ['支出', '收入'],
                selectedIndex: _type == 'expense' ? 0 : 1,
                primaryStyle: true,
                fontSize: 12,
                itemPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                onChanged: (i) => setState(() => _type = i == 0 ? 'expense' : 'income'),
              ),
            ],
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 128),
              children: [
                _buildToolbar(context, tp, cp),
                const SizedBox(height: 11),
                _buildSummaryCard(context, tp, total),
                const SizedBox(height: 11),
                _buildCategoryCard(context, tp, cp, total),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildToolbar(
    BuildContext context,
    TransactionProvider tp,
    CategoryProvider cp,
  ) {
    final t = context.tokens;
    final type = tp.dateRangeType;
    final String title = _periodTitle(tp);
    final segIndex = type == 'week' ? 0 : (type == 'year' ? 2 : (type == 'month' ? 1 : -1));
    final isCustom = type == 'custom';

    return AppCard(
      radius: 16,
      padding: const EdgeInsets.fromLTRB(8, 6, 7, 6),
      child: Row(
        children: [
          Expanded(
            child: Row(
              children: [
                if (!isCustom)
                  _navBtn(context, AppIcons.chevLeft, () => tp.previousPeriod()),
                Flexible(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: isCustom ? () => _pickCustomRange(tp) : null,
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        fontFeatures: const [FontFeature.tabularFigures()],
                        color: t.ink,
                      ),
                    ),
                  ),
                ),
                if (!isCustom)
                  _navBtn(context, AppIcons.chevRight, () => tp.nextPeriod()),
              ],
            ),
          ),
          PillSegmented(
            options: const ['周', '月', '年'],
            selectedIndex: segIndex,
            fontSize: 11.5,
            itemPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
            onChanged: (i) {
              final next = i == 0 ? 'week' : (i == 2 ? 'year' : 'month');
              tp.setDateRangeType(next, resetToCurrent: false);
            },
          ),
          const SizedBox(width: 5),
          _DateRangeBtn(
            active: isCustom,
            onTap: () => _pickCustomRange(tp),
          ),
          const SizedBox(width: 5),
          _FilterIconBtn(
            hasDot: tp.selectedCategoryId != null,
            onTap: () async {
              final all = [...cp.expenseCategories, ...cp.incomeCategories];
              final res = await showCategoryFilterSheet(
                context,
                categories: all,
                selectedCategoryId: tp.selectedCategoryId,
                subtitle: '按分类筛选本期统计与排行',
              );
              if (res == null) return;
              tp.setFilter(categoryId: res == -1 ? null : res);
            },
          ),
        ],
      ),
    );
  }

  Future<void> _pickCustomRange(TransactionProvider tp) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final firstDate = DateTime(2020, 1, 1);
    DateTime start;
    DateTime end;
    if (tp.dateRangeType == 'custom' && tp.customDateRange != null) {
      start = tp.customDateRange!.start;
      end = tp.customDateRange!.end;
    } else {
      final r = tp.currentDateRange;
      start = r.start;
      end = r.end;
    }
    if (end.isAfter(today)) end = today;
    if (start.isAfter(end)) start = end;
    if (start.isBefore(firstDate)) start = firstDate;
    if (end.isBefore(firstDate)) end = firstDate;

    final picked = await showDateRangePicker(
      context: context,
      firstDate: firstDate,
      lastDate: today,
      initialDateRange: DateTimeRange(start: start, end: end),
      helpText: '选择统计时间范围',
      saveText: '确定',
      cancelText: '取消',
      builder: (ctx, child) {
        final tokens = context.tokens;
        final base = Theme.of(ctx);
        return Theme(
          data: base.copyWith(
            colorScheme: base.colorScheme.copyWith(
              primary: tokens.primary,
              onPrimary: tokens.onPrimary,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked == null) return;
    tp.setCustomDateRange(picked.start, picked.end);
  }

  Widget _navBtn(BuildContext context, String icon, VoidCallback onTap) {
    final t = context.tokens;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: 24,
        height: 24,
        child: Center(child: AppIcon(icon, size: 14, color: t.ink2, strokeWidth: 2.1)),
      ),
    );
  }

  Widget _buildSummaryCard(BuildContext context, TransactionProvider tp, double total) {
    final t = context.tokens;
    final type = tp.dateRangeType;
    int divisor;
    if (type == 'week') {
      divisor = 7;
    } else if (type == 'year') {
      divisor = 365;
    } else if (type == 'custom') {
      final r = tp.currentDateRange;
      final days = r.end.difference(r.start).inDays + 1;
      divisor = days < 1 ? 1 : days;
    } else {
      divisor = DateTime(tp.currentDate.year, tp.currentDate.month + 1, 0).day;
    }
    final daily = total / divisor;
    final showMonthly = type == 'year';
    final label = _type == 'income' ? '总收入' : '总支出';
    return AppCard(
      radius: 22,
      padding: const EdgeInsets.fromLTRB(16, 15, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: t.ink2),
          ),
          const SizedBox(height: 3),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              '¥${NumberUtils.formatThousands(total)}',
              maxLines: 1,
              style: TextStyle(
                fontSize: 35,
                height: 1.16,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.8,
                fontFeatures: const [FontFeature.tabularFigures()],
                color: t.ink,
              ),
            ),
          ),
          const SizedBox(height: 13),
          Row(
            children: [
              Expanded(child: _subTile(context, '日均', daily, '÷ $divisor 天')),
              if (showMonthly) ...[
                const SizedBox(width: 9),
                Expanded(
                  child: _subTile(context, '月均', total / 12, '÷ 12 个月'),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _subTile(BuildContext context, String label, double value, String caption) {
    final t = context.tokens;
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 9, 12, 8),
      decoration: BoxDecoration(
        color: t.isGlass ? Colors.white.withValues(alpha: t.isDark ? 0.06 : 0.45) : t.surface2,
        borderRadius: BorderRadius.circular(14),
        border: t.isGlass
            ? Border.all(color: Colors.white.withValues(alpha: t.isDark ? 0.12 : 0.78))
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: t.ink2),
          ),
          const SizedBox(height: 2),
          FittedBox(
            alignment: Alignment.centerLeft,
            fit: BoxFit.scaleDown,
            child: Text(
              '¥${NumberUtils.formatThousands(value)}',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.3,
                fontFeatures: const [FontFeature.tabularFigures()],
                color: t.ink,
              ),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            caption,
            style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w500, color: t.ink3),
          ),
        ],
      ),
    );
  }

  List<_CatStat> _stats(TransactionProvider tp, CategoryProvider cp) {
    final map = <int, double>{};
    for (final Transaction tx in tp.transactions) {
      if (tx.type != _type) continue;
      map[tx.categoryId] = (map[tx.categoryId] ?? 0) + tx.amount;
    }
    final list = map.entries
        .map((e) => _CatStat(
              category: cp.getCategoryById(e.key),
              categoryId: e.key,
              amount: e.value,
            ))
        .where((e) => e.amount > 0)
        .toList()
      ..sort((a, b) => b.amount.compareTo(a.amount));
    return list;
  }

  Widget _buildCategoryCard(
    BuildContext context,
    TransactionProvider tp,
    CategoryProvider cp,
    double total,
  ) {
    final t = context.tokens;
    final stats = _stats(tp, cp);

    Widget body;
    if (tp.isLoading && stats.isEmpty) {
      body = const Padding(
        padding: EdgeInsets.symmetric(vertical: 40),
        child: Center(child: CircularProgressIndicator()),
      );
    } else if (stats.isEmpty) {
      body = Padding(
        padding: const EdgeInsets.symmetric(vertical: 38),
        child: Center(
          child: Text('本期暂无${_type == 'income' ? '收入' : '支出'}记录',
              style: TextStyle(fontSize: 13, color: t.ink3)),
        ),
      );
    } else {
      body = Column(
        children: [
          for (var i = 0; i < stats.length; i++) ...[
            if (i > 0) Divider(height: 1, thickness: 1, color: t.line2),
            _buildRankRow(context, stats[i], total, i, tp),
          ],
        ],
      );
    }

    return AppCard(
      radius: 22,
      padding: const EdgeInsets.fromLTRB(15, 4, 15, 6),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Row(
              children: [
                Text(
                  '分类排行',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: t.ink,
                  ),
                ),
                const Spacer(),
                Text(
                  '共 ${stats.length} 类',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: t.ink3,
                  ),
                ),
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: () => _showPieSheet(context, stats, total),
                  child: Container(
                    height: 24,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    decoration: BoxDecoration(
                      color: t.surface2,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: t.line),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AppIcon(
                          AppIcons.pie,
                          size: 12,
                          color: t.ink2,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '饼图',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: t.ink2,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          body,
        ],
      ),
    );
  }

  Widget _buildRankRow(
    BuildContext context,
    _CatStat stat,
    double total,
    int index,
    TransactionProvider tp,
  ) {
    final t = context.tokens;
    final pct = total > 0 ? stat.amount / total : 0.0;
    final catName = stat.category?.name ?? '未分类';
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _openDetail(context, stat, tp),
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
                child: AppIcon(
                  AppIcons.categoryIconName(catName),
                  size: 20,
                  color: t.primary,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Expanded(
                        child: Text(
                          catName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: t.ink,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '¥${NumberUtils.formatThousands(stat.amount)}',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.1,
                          fontFeatures: const [FontFeature.tabularFigures()],
                          color: t.ink,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(999),
                          child: Container(
                            height: 6,
                            color: t.barTrack,
                            alignment: Alignment.centerLeft,
                            child: FractionallySizedBox(
                              widthFactor: pct.clamp(0.015, 1.0).toDouble(),
                              child: Container(
                                decoration: BoxDecoration(
                                  color: _themeBarColor(context, index),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      SizedBox(
                        width: 42,
                        child: Text(
                          '${(pct * 100).toStringAsFixed(1)}%',
                          textAlign: TextAlign.right,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            fontFeatures: const [FontFeature.tabularFigures()],
                            color: t.ink3,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showPieSheet(BuildContext context, List<_CatStat> stats, double total) {
    showAppSheet<void>(
      context: context,
      builder: (sheetCtx) => _PieChartSheet(
        stats: stats,
        total: total,
        type: _type,
      ),
    );
  }

  void _openDetail(BuildContext context, _CatStat stat, TransactionProvider tp) {
    final range = tp.currentDateRange;
    final Category? category = stat.category;
    if (category == null) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CategoryDetailScreen(
          category: category,
          type: _type,
          dateRangeStart: range.start,
          dateRangeEnd: range.end,
          periodTitle: _periodTitle(tp),
        ),
      ),
    );
  }

  String _periodTitle(TransactionProvider tp) {
    final type = tp.dateRangeType;
    if (type == 'week') {
      final r = tp.currentDateRange;
      return '${qx.DateUtils.formatDay(r.start)} - ${qx.DateUtils.formatDay(r.end)}';
    }
    if (type == 'custom') {
      final r = tp.currentDateRange;
      final s = r.start;
      final e = r.end;
      final now = DateTime.now();
      if (s.year != e.year) {
        return '${s.year}年${qx.DateUtils.formatDay(s)} - ${e.year}年${qx.DateUtils.formatDay(e)}';
      }
      if (s.year != now.year) {
        return '${s.year}年${qx.DateUtils.formatDay(s)} - ${qx.DateUtils.formatDay(e)}';
      }
      return '${qx.DateUtils.formatDay(s)} - ${qx.DateUtils.formatDay(e)}';
    }
    if (type == 'year') return '${tp.currentDate.year}年';
    return '${tp.currentDate.year}年${tp.currentDate.month}月';
  }
}

class _DateRangeBtn extends StatelessWidget {
  final bool active;
  final VoidCallback onTap;

  const _DateRangeBtn({required this.active, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        width: 30,
        height: 30,
        decoration: BoxDecoration(
          color: active ? t.soft : t.surface2,
          borderRadius: BorderRadius.circular(10),
          border: active ? Border.all(color: t.primary, width: 1.2) : null,
        ),
        child: Center(
          child: AppIcon(
            AppIcons.navCal,
            size: 16,
            color: active ? t.primary : t.ink2,
          ),
        ),
      ),
    );
  }
}

class _FilterIconBtn extends StatelessWidget {
  final bool hasDot;
  final VoidCallback onTap;

  const _FilterIconBtn({required this.hasDot, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        width: 30,
        height: 30,
        decoration: BoxDecoration(
          color: t.surface2,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            AppIcon(AppIcons.filterIcon, size: 16, color: hasDot ? t.primary : t.ink2),
            if (hasDot)
              Positioned(
                top: 5,
                right: 5,
                child: Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: t.primary,
                    shape: BoxShape.circle,
                    border: Border.all(color: t.surface2, width: 1.5),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _CatStat {
  final Category? category;
  final int categoryId;
  final double amount;

  const _CatStat({this.category, required this.categoryId, required this.amount});
}

Color _themeBarColor(BuildContext context, int index) {
  final t = context.tokens;
  final colors = [t.bar1, t.bar2, t.bar3, t.bar4, t.bar5];
  return colors[index % colors.length];
}

String _piePctText(double pct) =>
    pct < 1.0 ? '<1%' : '${pct.toStringAsFixed(0)}%';

class _PieChartSheet extends StatefulWidget {
  final List<_CatStat> stats;
  final double total;
  final String type;

  const _PieChartSheet({
    required this.stats,
    required this.total,
    required this.type,
  });

  @override
  State<_PieChartSheet> createState() => _PieChartSheetState();
}

class _PieChartSheetState extends State<_PieChartSheet> {
  int _touchedIndex = -1;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final maxH = MediaQuery.of(context).size.height * 0.72;
    return AppSheet(
      padding: const EdgeInsets.fromLTRB(10, 10, 10, 18),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxH),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 0, 2, 4),
              child: Row(
                children: [
                  Text(
                    widget.type == 'income' ? '收入构成' : '支出构成',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: t.ink,
                    ),
                  ),
                  const Spacer(),
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    behavior: HitTestBehavior.opaque,
                    child: Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: t.surface2,
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: AppIcon(AppIcons.x, size: 14, color: t.ink2),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Flexible(child: _buildPieChartContent(context)),
          ],
        ),
      ),
    );
  }

  Widget _buildPieChartContent(BuildContext context) {
    if (widget.stats.isEmpty || widget.total <= 0) {
      return const SizedBox.shrink();
    }
    final t = context.tokens;
    final total = widget.total;

    const double lineWidth = 1.2;
    const double dotRadius = 3.0;
    const double popOffset = 8.0;
    const double labelSpacing = 22.0;
    const double textGap = 5.0;
    const double edgeMargin = 8.0;

    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        final h = constraints.maxHeight;

        // 占比低于 1% 的分类合并为一个汇总扇区（不叫"其他"，避免与"其他"分类混淆）
        final displayStats = <({String name, double amount, Color color})>[];
        double smallTotal = 0;
        int smallCount = 0;
        for (final stat in widget.stats) {
          final pct = total > 0 ? stat.amount / total * 100 : 0.0;
          if (pct < 1.0) {
            smallTotal += stat.amount;
            smallCount++;
          } else {
            displayStats.add((
              name: stat.category?.name ?? '未分类',
              amount: stat.amount,
              color: _themeBarColor(context, displayStats.length),
            ));
          }
        }
        if (smallCount > 0) {
          displayStats.add((
            name: '小额合计',
            amount: smallTotal,
            color: _themeBarColor(context, displayStats.length),
          ));
        }

        final entries = <_PieEntry>[];
        double currentAngle = -90;

        for (int i = 0; i < displayStats.length; i++) {
          final stat = displayStats[i];
          final sweepAngle = stat.amount / total * 360;
          final centerAngle = currentAngle + sweepAngle / 2;
          final angleRad = centerAngle * math.pi / 180;
          final isRight = math.cos(angleRad) >= 0;
          final percentage = stat.amount / total * 100;

          entries.add(_PieEntry(
            name: stat.name,
            amount: stat.amount,
            percentage: percentage,
            color: stat.color,
            angleRad: angleRad,
            isRight: isRight,
            index: i,
          ));

          currentAngle += sweepAngle;
        }

        final textStyle = TextStyle(
          fontSize: 12,
          color: t.ink,
          fontWeight: FontWeight.w500,
        );

        final tp = TextPainter(textDirection: TextDirection.ltr);
        double measureTextW(String text) {
          tp.text = TextSpan(text: text, style: textStyle);
          tp.layout();
          return tp.width;
        }

        double maxTextW = 0;
        for (final e in entries) {
          final tw = measureTextW('${e.name} ${_piePctText(e.percentage)}');
          if (tw > maxTextW) maxTextW = tw;
        }

        // 分类较多时，按"左右两侧 × 上下半区"4 组中标签最多的一组加高画布，
        // 保证每个标签都有足够垂直空间（超出部分可滚动查看），避免互相覆盖
        int groupCount(bool isRight, bool isTop) => entries
            .where((e) => e.isRight == isRight && (math.sin(e.angleRad) < 0) == isTop)
            .length;
        final maxGroupCount = math.max(
          math.max(groupCount(true, true), groupCount(true, false)),
          math.max(groupCount(false, true), groupCount(false, false)),
        );
        final minChartHForLabels = 2.0 *
            (maxGroupCount * labelSpacing +
                labelSpacing / 2 +
                edgeMargin +
                8.0 +
                4.0);
        final chartH = math.max(math.max(300.0, h), minChartHForLabels);
        final cy = chartH / 2;
        final dotColX = w / 2 - edgeMargin - dotRadius - textGap - maxTextW;

        final maxRByWidth = dotColX - 20;
        final maxRByHeight = cy - edgeMargin - 8;
        final outerRadius = math.max(math.min(maxRByWidth, maxRByHeight), 55.0);
        final centerRadius = outerRadius * 0.55;
        final sectionRadius = outerRadius - centerRadius;

        double minRFor(_PieEntry e) {
          final isTouched = e.index == _touchedIndex;
          return isTouched ? outerRadius + popOffset : outerRadius;
        }

        for (final e in entries) {
          e.dotX = e.isRight ? dotColX : -dotColX;
        }

        // 在 [rangeTop, rangeBot] 范围内摆放一组标签：
        // 尽量贴近各自扇形的自然高度，间距不够时向两端撑开，最后在半区内垂直居中
        void positionGroup(List<_PieEntry> group, double rangeTop, double rangeBot) {
          if (group.isEmpty) return;
          group.sort((a, b) => a.naturalY.compareTo(b.naturalY));

          group[0].adjustedY = group[0].naturalY.clamp(rangeTop, rangeBot);
          for (int i = 1; i < group.length; i++) {
            final minY = group[i - 1].adjustedY! + labelSpacing;
            group[i].adjustedY =
                math.max(group[i].naturalY, minY).clamp(rangeTop, rangeBot);
          }

          if (group.last.adjustedY! >= rangeBot) {
            group.last.adjustedY = rangeBot;
            for (int i = group.length - 2; i >= 0; i--) {
              final maxY = group[i + 1].adjustedY! - labelSpacing;
              group[i].adjustedY =
                  math.min(group[i].naturalY, maxY).clamp(rangeTop, rangeBot);
            }
          }

          if (group.first.adjustedY! <= rangeTop &&
              (group.length - 1) * labelSpacing > rangeBot - rangeTop) {
            final spacing =
                group.length > 1 ? (rangeBot - rangeTop) / (group.length - 1) : 0.0;
            for (int i = 0; i < group.length; i++) {
              group[i].adjustedY =
                  (rangeTop + i * spacing).clamp(rangeTop, rangeBot);
            }
          }

          // 组内垂直居中，充分利用饼图上方和下方的空白
          final firstY = group.first.adjustedY!;
          final lastY = group.last.adjustedY!;
          final wanted = (rangeTop + rangeBot - firstY - lastY) / 2;
          final shift = wanted.clamp(rangeTop - firstY, rangeBot - lastY);
          if (shift != 0) {
            for (final e in group) {
              e.adjustedY = e.adjustedY! + shift;
            }
          }
        }

        void positionLabels(List<_PieEntry> side) {
          if (side.isEmpty) return;
          final topLimit = -cy + edgeMargin + 8.0;
          final bottomLimit = cy - edgeMargin - 8.0;

          for (final e in side) {
            final sinA = math.sin(e.angleRad);
            final mr = minRFor(e);
            e.naturalY = mr * sinA;
          }

          // 按上下半区分组摆放：标签保持在扇形所在的半区，
          // 引线斜线不会横穿饼图，指向关系一目了然
          positionGroup(
              side.where((e) => e.naturalY < 0).toList(), topLimit, -labelSpacing / 2);
          positionGroup(
              side.where((e) => e.naturalY >= 0).toList(), labelSpacing / 2, bottomLimit);
        }

        positionLabels(entries.where((e) => e.isRight).toList());
        positionLabels(entries.where((e) => !e.isRight).toList());

        for (final e in entries) {
          final isTouched = e.index == _touchedIndex;
          final touchOuterR = isTouched ? outerRadius + popOffset : outerRadius;
          final sinA = math.sin(e.angleRad);
          final cosA = math.cos(e.angleRad);
          final dotY = e.adjustedY!;
          final dotX = e.dotX;

          e.startX = touchOuterR * cosA;
          e.startY = touchOuterR * sinA;

          // 引线统一为：沿扇形角度方向延伸一小段到肘点，再一条斜线直连标签圆点，
          // 每条线独立呈扇形展开，可以清楚追溯标签属于哪块扇形
          final rMin = touchOuterR + 8.0;
          e.elbowX = rMin * cosA;
          e.elbowY = rMin * sinA;
          e.midX = dotX;
          e.midY = e.elbowY;

          // 若肘点到圆点的斜线会擦过饼图，则退化为"横向+竖向"三段线绕开饼图
          final ddx = dotX - e.elbowX;
          final ddy = dotY - e.elbowY;
          final len2 = ddx * ddx + ddy * ddy;
          final double closestDist;
          if (len2 <= 0.0001) {
            closestDist = rMin;
          } else {
            final tVal = (-(e.elbowX * ddx + e.elbowY * ddy) / len2).clamp(0.0, 1.0);
            final px = e.elbowX + tVal * ddx;
            final py = e.elbowY + tVal * ddy;
            closestDist = math.sqrt(px * px + py * py);
          }
          e.useThreeSeg = closestDist < outerRadius + 4.0;
        }

        final sections = <PieChartSectionData>[];
        final labels = <_PieLabelData>[];

        final titleR = centerRadius + sectionRadius * 0.55;

        for (final e in entries) {
          final isTouched = e.index == _touchedIndex;
          final radius = isTouched ? sectionRadius + popOffset : sectionRadius;
          final titleFontSize = e.percentage >= 15.0 ? 12.0 : (e.percentage >= 8.0 ? 11.0 : 10.0);
          final titleText = _piePctText(e.percentage);

          // 仅当扇形弧长足以容纳文字时才在扇区内显示百分比，
          // 避免分类过多时相邻薄扇形的文字互相覆盖
          final titleTp = TextPainter(
            text: TextSpan(
              text: titleText,
              style: TextStyle(fontSize: titleFontSize, fontWeight: FontWeight.w600),
            ),
            textDirection: TextDirection.ltr,
          )..layout();
          final arcLen = (e.percentage / 100) * 2 * math.pi * titleR;
          final showTitle = arcLen > titleTp.width + 8;

          sections.add(
            PieChartSectionData(
              value: e.amount,
              color: e.color,
              title: showTitle ? titleText : '',
              radius: radius,
              titleStyle: TextStyle(
                fontSize: titleFontSize,
                fontWeight: FontWeight.w600,
                color: Colors.white,
                shadows: const [
                  Shadow(
                    blurRadius: 2,
                    color: Color(0x66000000),
                    offset: Offset(0, 1),
                  ),
                ],
              ),
              titlePositionPercentageOffset: 0.55,
            ),
          );

          labels.add(_PieLabelData(
            text: '${e.name} ${_piePctText(e.percentage)}',
            color: e.color,
            startX: e.startX,
            startY: e.startY,
            elbowX: e.elbowX,
            elbowY: e.elbowY,
            midX: e.dotX,
            midY: e.elbowY,
            dotX: e.dotX,
            dotY: e.adjustedY!,
            isRight: e.isRight,
            useThreeSeg: e.useThreeSeg,
          ));
        }

        return SingleChildScrollView(
          child: SizedBox(
            height: chartH,
            width: w,
            child: Stack(
              alignment: Alignment.center,
              clipBehavior: Clip.none,
              children: [
                PieChart(
                  PieChartData(
                    sections: sections,
                    sectionsSpace: 2,
                    centerSpaceRadius: centerRadius,
                    startDegreeOffset: -90,
                    borderData: FlBorderData(show: false),
                    pieTouchData: PieTouchData(
                      touchCallback: (event, response) {
                        if (event is FlTapUpEvent) {
                          final touchedSection = response?.touchedSection;
                          final newIndex = touchedSection?.touchedSectionIndex ?? -1;
                          setState(() {
                            _touchedIndex = (_touchedIndex == newIndex) ? -1 : newIndex;
                          });
                        }
                      },
                    ),
                  ),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      widget.type == 'income' ? '总收入' : '总支出',
                      style: TextStyle(
                        fontSize: 12,
                        color: t.ink3,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '¥${NumberUtils.formatThousands(total)}',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        fontFeatures: const [FontFeature.tabularFigures()],
                        color: t.ink,
                      ),
                    ),
                  ],
                ),
                Positioned.fill(
                  child: CustomPaint(
                    painter: _PieLeaderPainter(
                      labels: labels,
                      lineWidth: lineWidth,
                      dotRadius: dotRadius,
                      textGap: textGap,
                      textStyle: textStyle,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _PieEntry {
  final String name;
  final double amount;
  final double percentage;
  final Color color;
  final double angleRad;
  final bool isRight;
  final int index;
  double startX = 0;
  double startY = 0;
  double elbowX = 0;
  double elbowY = 0;
  double midX = 0;
  double midY = 0;
  bool useThreeSeg = false;
  double naturalY = 0;
  double dotX = 0;
  double? adjustedY;

  _PieEntry({
    required this.name,
    required this.amount,
    required this.percentage,
    required this.color,
    required this.angleRad,
    required this.isRight,
    required this.index,
  });
}

class _PieLabelData {
  final String text;
  final Color color;
  final double startX;
  final double startY;
  final double elbowX;
  final double elbowY;
  final double midX;
  final double midY;
  final double dotX;
  final double dotY;
  final bool isRight;
  final bool useThreeSeg;

  _PieLabelData({
    required this.text,
    required this.color,
    required this.startX,
    required this.startY,
    required this.elbowX,
    required this.elbowY,
    required this.midX,
    required this.midY,
    required this.dotX,
    required this.dotY,
    required this.isRight,
    required this.useThreeSeg,
  });
}

class _PieLeaderPainter extends CustomPainter {
  final List<_PieLabelData> labels;
  final double lineWidth;
  final double dotRadius;
  final double textGap;
  final TextStyle textStyle;

  _PieLeaderPainter({
    required this.labels,
    required this.lineWidth,
    required this.dotRadius,
    required this.textGap,
    required this.textStyle,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;

    for (final label in labels) {
      final paint = Paint()
        ..color = label.color
        ..strokeWidth = lineWidth
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round;

      final dotPaint = Paint()
        ..color = label.color
        ..style = PaintingStyle.fill;

      final start = Offset(cx + label.startX, cy + label.startY);
      final elbow = Offset(cx + label.elbowX, cy + label.elbowY);
      final mid = Offset(cx + label.midX, cy + label.midY);
      final dot = Offset(cx + label.dotX, cy + label.dotY);

      canvas.drawLine(start, elbow, paint);
      if (label.useThreeSeg) {
        // 斜线会擦过饼图时的绕行方案：横向 + 竖向
        canvas.drawLine(elbow, mid, paint);
        canvas.drawLine(mid, dot, paint);
      } else {
        // 一条斜线直连标签圆点
        canvas.drawLine(elbow, dot, paint);
      }

      canvas.drawCircle(dot, dotRadius, dotPaint);

      final textPainter = TextPainter(
        text: TextSpan(text: label.text, style: textStyle),
        textDirection: TextDirection.ltr,
      )..layout();

      final double textX;
      if (label.isRight) {
        textX = dot.dx + textGap;
      } else {
        textX = dot.dx - textGap - textPainter.width;
      }
      final textY = dot.dy - textPainter.height / 2;

      textPainter.paint(canvas, Offset(textX, textY));
    }
  }

  @override
  bool shouldRepaint(covariant _PieLeaderPainter oldDelegate) =>
      labels != oldDelegate.labels;
}
