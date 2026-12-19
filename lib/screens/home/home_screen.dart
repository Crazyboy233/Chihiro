import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../constants/app_tokens.dart';
import '../../constants/icons.dart';
import '../../models/transaction.dart';
import '../../providers/category_provider.dart';
import '../../providers/transaction_provider.dart';
import '../../utils/date_utils.dart' as qx;
import '../../utils/number_utils.dart';
import '../../widgets/app_background.dart';
import '../../widgets/app_icon.dart';
import '../../widgets/app_ui.dart';
import '../../widgets/transaction_widgets.dart';
import '../search/search_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final ScrollController _scrollController = ScrollController();
  bool _showBackToTop = false;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final tp = context.read<TransactionProvider>();
      tp.loadHome();
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final pos = _scrollController.position;
    if (pos.pixels >= pos.maxScrollExtent - 400) {
      context.read<TransactionProvider>().loadMoreHome();
    }
    final pastOneScreen = pos.pixels > pos.viewportDimension;
    if (pastOneScreen && !_showBackToTop) {
      setState(() => _showBackToTop = true);
    } else if (!pastOneScreen && _showBackToTop && pos.pixels <= 8) {
      setState(() => _showBackToTop = false);
    }
  }

  Future<void> _scrollToTop() async {
    if (!_scrollController.hasClients) return;
    await _scrollController.animateTo(
      0,
      duration: const Duration(milliseconds: 420),
      curve: Curves.easeOutCubic,
    );
    if (mounted && _showBackToTop) {
      setState(() => _showBackToTop = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tp = context.watch<TransactionProvider>();
    final cp = context.watch<CategoryProvider>();
    final t = context.tokens;

    final homeTxs = tp.homeTransactions;
    final filteredCategoryId = tp.homeFilterCategoryId;
    final filteredCategory = filteredCategoryId == null
        ? null
        : cp.getCategoryById(filteredCategoryId);

    return AppPage(
      child: Column(
        children: [
          AppHeader(
            title: 'Chihiro',
            isBrand: true,
            actions: [
              AppIconBtn(
                icon: AppIcons.searchIcon,
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const SearchScreen()),
                  );
                },
              ),
              AppIconBtn(
                icon: AppIcons.filterIcon,
                hasDot: filteredCategoryId != null,
                onTap: () async {
                  final all = [...cp.expenseCategories, ...cp.incomeCategories];
                  final res = await showCategoryFilterSheet(
                    context,
                    categories: all,
                    selectedCategoryId: tp.homeFilterCategoryId,
                  );
                  if (res == null) return;
                  tp.setHomeFilter(res == -1 ? null : res);
                },
              ),
            ],
          ),
          Expanded(
            child: Stack(
              children: [
                RefreshIndicator(
                  onRefresh: () => context.read<TransactionProvider>().loadHome(),
                  child: ListView(
                    controller: _scrollController,
                    padding: const EdgeInsets.only(bottom: 128),
                    children: [
                  _HeroCard(
                    month: tp.homeMonth,
                    summary: tp.homeSummary,
                  ),
                  if (filteredCategoryId != null)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 2),
                      child: Row(
                        children: [
                          GestureDetector(
                            onTap: () => context
                                .read<TransactionProvider>()
                                .clearHomeFilter(),
                            child: Container(
                              height: 28,
                              padding: const EdgeInsets.fromLTRB(11, 0, 9, 0),
                              decoration: BoxDecoration(
                                color: t.soft,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    filteredCategory?.name ?? '已筛选分类',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                      color: t.primary,
                                    ),
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    '×',
                                    style: TextStyle(
                                      fontSize: 14,
                                      height: 1,
                                      color: t.primary.withValues(alpha: 0.75),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  if (homeTxs.isEmpty)
                    _EmptyState(
                      icon: AppIcons.navChart,
                      text: filteredCategoryId != null ? '该分类下暂无流水' : '暂无记录',
                    )
                  else ...[
                    ..._buildMonthGroups(context, tp, cp),
                    _buildListFooter(context, tp),
                  ],
                ],
              ),
            ),
            Positioned(
              left: 18,
              bottom: 98,
              child: IgnorePointer(
                ignoring: !_showBackToTop,
                child: AnimatedSlide(
                  offset: _showBackToTop ? Offset.zero : const Offset(0, 0.15),
                  duration: const Duration(milliseconds: 180),
                  curve: Curves.easeOut,
                  child: AnimatedOpacity(
                    opacity: _showBackToTop ? 1 : 0,
                    duration: const Duration(milliseconds: 180),
                    child: _buildBackToTopButton(context),
                  ),
                ),
              ),
            ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBackToTopButton(BuildContext context) {
    final t = context.tokens;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _scrollToTop,
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: t.isGlass ? t.xbtnBg : t.surface,
          shape: BoxShape.circle,
          border: !t.isGlass && t.cardBorder.a > 0
              ? Border.all(color: t.cardBorder)
              : null,
          boxShadow: t.isGlass ? t.xbtnShadow : t.shadowCard,
        ),
        child: Center(
          child: Transform.rotate(
            angle: math.pi,
            child: AppIcon(
              AppIcons.chevDown,
              size: 20,
              color: t.primary,
              strokeWidth: 2.2,
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _buildMonthGroups(
    BuildContext context,
    TransactionProvider tp,
    CategoryProvider cp,
  ) {
    final t = context.tokens;
    final now = tp.homeMonth;
    final byMonth = <String, List<Transaction>>{};
    for (final tx in tp.homeTransactions) {
      final d = qx.DateUtils.parseDate(tx.date);
      final key = '${d.year}-${d.month.toString().padLeft(2, '0')}';
      byMonth.putIfAbsent(key, () => []).add(tx);
    }
    final keys = byMonth.keys.toList()..sort((a, b) => b.compareTo(a));
    final widgets = <Widget>[];
    for (final key in keys) {
      final list = byMonth[key]!;
      final firstDate = qx.DateUtils.parseDate(list.first.date);
      final isCurrentMonth = firstDate.year == now.year && firstDate.month == now.month;
      widgets.add(
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 2),
          child: Row(
            children: [
              Text(
                '${firstDate.year}年${firstDate.month}月',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.2,
                  color: t.ink,
                ),
              ),
              const Spacer(),
              if (isCurrentMonth)
                Text(
                  '本月',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: t.ink3,
                  ),
                )
              else
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => SearchScreen(presetMonth: firstDate),
                      ),
                    );
                  },
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '更早',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: t.ink3,
                        ),
                      ),
                      const SizedBox(width: 2),
                      AppIcon(AppIcons.chevRight, size: 11, color: t.ink3, strokeWidth: 2),
                    ],
                  ),
                ),
            ],
          ),
        ),
      );

      // 按日分组
      final byDay = <DateTime, List<Transaction>>{};
      for (final tx in list) {
        final d = qx.DateUtils.parseDate(tx.date);
        final dayKey = DateTime(d.year, d.month, d.day);
        byDay.putIfAbsent(dayKey, () => []).add(tx);
      }
      final days = byDay.keys.toList()..sort((a, b) => b.compareTo(a));
      for (final day in days) {
        final dayTxs = byDay[day]!;
        final dayExpense = dayTxs
            .where((e) => e.type == 'expense')
            .fold<double>(0, (sum, e) => sum + e.amount);
        widgets.add(
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 6),
            child: Row(
              children: [
                Text(
                  '${day.month}月${day.day}日 ${_weekday(day)}',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: t.ink2,
                  ),
                ),
                const Spacer(),
                if (dayExpense > 0)
                  Text(
                    '支出 ¥${NumberUtils.formatThousands(dayExpense)}',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: t.ink3,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
              ],
            ),
          ),
        );
        widgets.add(
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: AppCard(
              radius: 18,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Column(
                children: [
                  for (var i = 0; i < dayTxs.length; i++) ...[
                    if (i > 0) Divider(height: 1, thickness: 1, color: t.line2),
                    TransactionRow(
                      transaction: dayTxs[i],
                      category: cp.getCategoryById(dayTxs[i].categoryId),
                      onTap: () => showTransactionDetailSheet(context, dayTxs[i]),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      }
    }
    return widgets;
  }

  Widget _buildListFooter(BuildContext context, TransactionProvider tp) {
    final t = context.tokens;
    if (tp.homeLoadingMore) {
      return Padding(
        padding: const EdgeInsets.only(top: 16, bottom: 4),
        child: Center(
          child: SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(strokeWidth: 2, color: t.ink3),
          ),
        ),
      );
    }
    if (tp.homeHasMore) {
      return Padding(
        padding: const EdgeInsets.only(top: 14, bottom: 4),
        child: Center(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => context.read<TransactionProvider>().loadMoreHome(),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
              child: Text(
                '加载更多',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: t.ink3,
                ),
              ),
            ),
          ),
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.only(top: 14, bottom: 4),
      child: Center(
        child: Text(
          '已经到底了',
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w500,
            color: t.ink3.withValues(alpha: 0.7),
          ),
        ),
      ),
    );
  }

  String _weekday(DateTime d) {
    const names = ['周一', '周二', '周三', '周四', '周五', '周六', '周日'];
    return names[d.weekday - 1];
  }
}

class _HeroCard extends StatelessWidget {
  final DateTime month;
  final Map<String, double> summary;

  const _HeroCard({required this.month, required this.summary});

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final balance = summary['balance'] ?? 0;
    final income = summary['income'] ?? 0;
    final expense = summary['expense'] ?? 0;
    final onHero = t.onHero;
    final balanceText =
        '${balance > 0 ? '+' : balance < 0 ? '-' : ''}¥${NumberUtils.formatThousands(balance.abs())}';

    final colors = t.heroColors.length >= 2
        ? t.heroColors
        : <Color>[t.primary, t.deep];

    final heroContent = Padding(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 15),
      child: Stack(
        children: [
          Positioned(
            right: -46,
            top: -70,
            width: 170,
            height: 170,
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    Colors.white.withValues(alpha: t.isGlass ? 0.85 : 0.22),
                    Colors.white.withValues(alpha: 0),
                  ],
                  stops: const [0, 0.68],
                ),
              ),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '本月结余',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.3,
                      color: onHero.withValues(alpha: t.isGlass ? 0.75 : 0.76),
                    ),
                  ),
                  Text(
                    '${month.year}年${month.month}月',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w500,
                      color: onHero.withValues(alpha: t.isGlass ? 0.55 : 0.6),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  balanceText,
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 36,
                    height: 1.15,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.8,
                    fontFeatures: const [FontFeature.tabularFigures()],
                    color: onHero,
                  ),
                ),
              ),
              const SizedBox(height: 11),
              Row(
                children: [
                  Expanded(
                    child: _HeroSub(
                      label: '收入',
                      value: income,
                      dotColor: t.income,
                      valueColor: t.isGlass ? t.incomeInk : onHero,
                    ),
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: _HeroSub(
                      label: '支出',
                      value: expense,
                      dotColor: t.expense,
                      valueColor: t.isGlass ? t.expenseInk : onHero,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );

    Widget inner = heroContent;
    if (t.isGlass && AppEffects.glassBlurEnabled) {
      inner = ClipRRect(
        borderRadius: BorderRadius.circular(26),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: t.glassBlur, sigmaY: t.glassBlur),
          child: heroContent,
        ),
      );
    }
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: colors,
        ),
        borderRadius: BorderRadius.circular(26),
        border: t.heroBorder.a > 0 ? Border.all(color: t.heroBorder) : null,
        boxShadow: t.heroShadow,
      ),
      child: inner,
    );
  }
}

class _HeroSub extends StatelessWidget {
  final String label;
  final double value;
  final Color dotColor;
  final Color valueColor;

  const _HeroSub({
    required this.label,
    required this.value,
    required this.dotColor,
    required this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final labelColor = t.isGlass ? t.ink2 : t.onHero.withValues(alpha: 0.74);
    return Container(
      padding: const EdgeInsets.fromLTRB(11, 8, 11, 8),
      decoration: BoxDecoration(
        color: t.isGlass
            ? Colors.white.withValues(alpha: 0.58)
            : Colors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(14),
        border: t.isGlass
            ? Border.all(color: Colors.white.withValues(alpha: 0.94))
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
              ),
              const SizedBox(width: 5),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: labelColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            '¥${NumberUtils.formatThousands(value)}',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.2,
              fontFeatures: const [FontFeature.tabularFigures()],
              color: valueColor,
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final String icon;
  final String text;

  const _EmptyState({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Padding(
      padding: const EdgeInsets.only(top: 110),
      child: Column(
        children: [
          AppIcon(icon, size: 54, color: t.ink3),
          const SizedBox(height: 14),
          Text(text, style: TextStyle(fontSize: 14, color: t.ink2)),
        ],
      ),
    );
  }
}
