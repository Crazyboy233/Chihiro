import 'dart:math' as math;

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
  bool _showPie = false;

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
    final String title;
    if (type == 'week') {
      final r = tp.currentDateRange;
      title = '${qx.DateUtils.formatDay(r.start)} - ${qx.DateUtils.formatDay(r.end)}';
    } else if (type == 'year') {
      title = '${tp.currentDate.year}年';
    } else {
      title = '${tp.currentDate.year}年${tp.currentDate.month}月';
    }
    final segIndex = type == 'week' ? 0 : (type == 'year' ? 2 : 1);

    return AppCard(
      radius: 16,
      padding: const EdgeInsets.fromLTRB(8, 6, 7, 6),
      child: Row(
        children: [
          Expanded(
            child: Row(
              children: [
                _navBtn(context, AppIcons.chevLeft, () {
                  if (type != 'custom') tp.previousPeriod();
                }),
                Flexible(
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
                _navBtn(context, AppIcons.chevRight, () {
                  if (type != 'custom') tp.nextPeriod();
                }),
              ],
            ),
          ),
          PillSegmented(
            options: const ['周', '月', '年'],
            selectedIndex: segIndex,
            fontSize: 12,
            itemPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            onChanged: (i) {
              final next = i == 0 ? 'week' : (i == 2 ? 'year' : 'month');
              tp.setDateRangeType(next, resetToCurrent: false);
            },
          ),
          const SizedBox(width: 6),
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
    final accent = _type == 'income' ? t.income : t.expense;
    final accentSoft = _type == 'income' ? t.incomeSoft : t.expenseSoft;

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
    } else if (_showPie) {
      body = _buildPie(context, stats, total, accent, accentSoft);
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
                  _showPie ? '分类占比' : '分类排行',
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
                  onTap: () => setState(() => _showPie = !_showPie),
                  child: Container(
                    height: 24,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    decoration: BoxDecoration(
                      color: _showPie ? t.soft : t.surface2,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: _showPie ? t.primary : t.line),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AppIcon(
                          AppIcons.pie,
                          size: 12,
                          color: _showPie ? t.primary : t.ink2,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '饼图',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: _showPie ? FontWeight.w800 : FontWeight.w600,
                            color: _showPie ? t.primary : t.ink2,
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

  Color _barColor(BuildContext context, int index) {
    final t = context.tokens;
    final colors = [t.bar1, t.bar2, t.bar3, t.bar4, t.bar5];
    return colors[index % colors.length];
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
                                  color: _barColor(context, index),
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

  Widget _buildPie(
    BuildContext context,
    List<_CatStat> stats,
    double total,
    Color accent,
    Color accentSoft,
  ) {
    final t = context.tokens;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 6, bottom: 10),
          child: SizedBox(
            width: 172,
            height: 172,
            child: Stack(
              alignment: Alignment.center,
              children: [
                CustomPaint(
                  size: const Size(172, 172),
                  painter: _DonutPainter(
                    values: stats.map((e) => total > 0 ? e.amount / total : 0.0).toList(),
                    colors: [for (var i = 0; i < stats.length; i++) _barColor(context, i)],
                  ),
                ),
                Container(
                  width: 104,
                  height: 104,
                  decoration: BoxDecoration(
                    color: t.isGlass ? t.surface.withValues(alpha: 0.72) : t.surface,
                    shape: BoxShape.circle,
                    border: Border.all(color: t.line2),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        _type == 'income' ? '总收入' : '总支出',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: t.ink3,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            '¥${NumberUtils.formatThousands(total)}',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              fontFeatures: const [FontFeature.tabularFigures()],
                              color: t.ink,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 2),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisExtent: 26,
            crossAxisSpacing: 12,
          ),
          itemCount: stats.length,
          itemBuilder: (context, i) {
            final s = stats[i];
            final pct = total > 0 ? s.amount / total * 100 : 0.0;
            final tp = context.read<TransactionProvider>();
            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => _openDetail(context, s, tp),
              child: Row(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: _barColor(context, i),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      s.category?.name ?? '未分类',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: t.ink2,
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '${pct.toStringAsFixed(1)}%',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      fontFeatures: const [FontFeature.tabularFigures()],
                      color: t.ink,
                    ),
                  ),
                ],
              ),
            );
          },
        ),
        const SizedBox(height: 11),
        Text(
          '点图例查看该类流水 · 可继续编辑',
          style: TextStyle(fontSize: 10.5, color: t.ink3),
        ),
        const SizedBox(height: 4),
      ],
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
    if (type == 'year') return '${tp.currentDate.year}年';
    return '${tp.currentDate.year}年${tp.currentDate.month}月';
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

class _DonutPainter extends CustomPainter {
  final List<double> values;
  final List<Color> colors;

  _DonutPainter({required this.values, required this.colors});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    const stroke = 34.0;
    final radius = size.width / 2 - stroke / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);
    var start = -math.pi / 2;
    for (var i = 0; i < values.length; i++) {
      final sweep = values[i] * 2 * math.pi;
      final paint = Paint()
        ..color = colors[i]
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..isAntiAlias = true;
      canvas.drawArc(rect, start, sweep, false, paint);
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(_DonutPainter oldDelegate) =>
      oldDelegate.values != values || oldDelegate.colors != colors;
}
