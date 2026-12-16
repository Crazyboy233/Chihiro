import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../constants/app_tokens.dart';
import '../../models/category.dart';
import '../../models/transaction.dart';
import '../../providers/theme_provider.dart';
import '../../services/database_service.dart';
import '../../utils/date_utils.dart' as qx;
import '../../utils/number_utils.dart';
import '../../widgets/app_background.dart';

class AppearanceScreen extends StatefulWidget {
  const AppearanceScreen({super.key});

  @override
  State<AppearanceScreen> createState() => _AppearanceScreenState();
}

class _AppearanceScreenState extends State<AppearanceScreen> {
  _HomePreviewData? _previewData;

  @override
  void initState() {
    super.initState();
    _loadPreviewData();
  }

  /// 读取当前账本本月的真实数据，供主题卡中的首页预览使用
  Future<void> _loadPreviewData() async {
    final now = qx.DateUtils.getBeijingTime();
    final start = DateTime(now.year, now.month, 1);
    final end = DateTime(now.year, now.month + 1, 0, 23, 59, 59);
    final monthLabel = '${now.year}年${now.month}月';
    try {
      final summary =
          await DatabaseService.instance.getSummaryByDateRange(start, end);
      final transactions = await DatabaseService.instance
          .getTransactions(startDate: start, endDate: end);
      final expenseCats =
          await DatabaseService.instance.getCategories('expense');
      final incomeCats =
          await DatabaseService.instance.getCategories('income');
      final categories = <int, Category>{
        for (final c in [...expenseCats, ...incomeCats])
          if (c.id != null) c.id!: c,
      };
      if (!mounted) return;
      setState(() {
        _previewData = _HomePreviewData(
          summary: summary,
          transactions: transactions.take(6).toList(),
          categories: categories,
          monthLabel: monthLabel,
        );
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _previewData = _HomePreviewData(
          summary: const {'income': 0, 'expense': 0, 'balance': 0},
          transactions: const [],
          categories: const {},
          monthLabel: monthLabel,
        );
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = context.watch<ThemeProvider>();
    final t = context.tokens;
    final platformBrightness = MediaQuery.platformBrightnessOf(context);
    final effectiveDark = switch (themeProvider.themeMode) {
      ThemeMode.light => false,
      ThemeMode.dark => true,
      ThemeMode.system => platformBrightness == Brightness.dark,
    };

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: AppBackground(
        child: SafeArea(
          child: Column(
            children: [
              _buildTopBar(context, t),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 6, 20, 28),
                  children: [
                    _sectionTitle(t, '深浅模式'),
                    const SizedBox(height: 10),
                    _buildModeTiles(context, themeProvider, t),
                    const SizedBox(height: 24),
                    _sectionTitle(t, '主题色'),
                    const SizedBox(height: 10),
                    _buildThemeGrid(
                      context,
                      themeProvider,
                      t,
                      effectiveDark: effectiveDark,
                      data: _previewData,
                    ),
                    const SizedBox(height: 24),
                    _sectionTitle(t, '材质'),
                    const SizedBox(height: 10),
                    _buildMaterialTiles(context, themeProvider, t),
                    const SizedBox(height: 26),
                    Center(
                      child: Text(
                        '切换后立即应用到全部页面',
                        style: TextStyle(
                          fontSize: 12,
                          color: t.ink3,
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
    );
  }

  Widget _buildTopBar(BuildContext context, AppTokens t) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      child: Row(
        children: [
          _CircleButton(
            icon: Icons.arrow_back,
            onTap: () => Navigator.of(context).maybePop(),
          ),
          const Expanded(
            child: Center(
              child: Text(
                '外观',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
              ),
            ),
          ),
          const SizedBox(width: 42),
        ],
      ),
    );
  }

  Widget _sectionTitle(AppTokens t, String title) {
    return Text(
      title,
      style: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w700,
        color: t.ink,
        letterSpacing: 0.2,
      ),
    );
  }

  Widget _buildModeTiles(
    BuildContext context,
    ThemeProvider provider,
    AppTokens t,
  ) {
    final options = <(ThemeMode, String, IconData)>[
      (ThemeMode.light, '浅色', Icons.light_mode_outlined),
      (ThemeMode.dark, '深色', Icons.dark_mode_outlined),
      (ThemeMode.system, '跟随系统', Icons.settings_suggest_outlined),
    ];

    return Row(
      children: [
        for (var i = 0; i < options.length; i++) ...[
          if (i > 0) const SizedBox(width: 10),
          Expanded(
            child: _OptionTile(
              label: options[i].$2,
              icon: options[i].$3,
              selected: provider.themeMode == options[i].$1,
              onTap: () => provider.setThemeMode(options[i].$1),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildThemeGrid(
    BuildContext context,
    ThemeProvider provider,
    AppTokens t, {
    required bool effectiveDark,
    required _HomePreviewData? data,
  }) {
    final normalThemes = AppTokens.themeIds.where((id) => id != 'glass').toList();

    return Column(
      children: [
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 0.82,
          ),
          itemCount: normalThemes.length,
          itemBuilder: (context, index) {
            final id = normalThemes[index];
            return _ThemeCard(
              id: id,
              previewTokens: provider.previewTokens(id, dark: effectiveDark),
              selected: provider.themeId == id,
              onTap: () => provider.setThemeId(id),
              compact: true,
              data: data,
            );
          },
        ),
        const SizedBox(height: 12),
        _ThemeCard(
          id: 'glass',
          previewTokens: provider.previewTokens('glass', dark: effectiveDark),
          selected: provider.themeId == 'glass',
          onTap: () => provider.setThemeId('glass'),
          compact: false,
          data: data,
        ),
      ],
    );
  }

  Widget _buildMaterialTiles(
    BuildContext context,
    ThemeProvider provider,
    AppTokens t,
  ) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _MaterialTile(
                label: '普通',
                caption: '纯色底 · 实色卡片',
                selected: provider.material == AppMaterial.normal,
                preview: _MaterialPreview(
                  isGlass: false,
                  tokens: provider.previewTokens(
                    provider.themeId,
                    dark: t.isDark,
                    material: AppMaterial.normal,
                  ),
                ),
                onTap: () => provider.setMaterial(AppMaterial.normal),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _MaterialTile(
                label: '玻璃',
                caption: '半透明毛玻璃 · 模糊高光',
                selected: provider.material == AppMaterial.glass,
                preview: _MaterialPreview(
                  isGlass: true,
                  tokens: provider.previewTokens(
                    provider.themeId,
                    dark: t.isDark,
                    material: AppMaterial.glass,
                  ),
                ),
                onTap: () => provider.setMaterial(AppMaterial.glass),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Align(
          alignment: Alignment.centerLeft,
          child: Text(
            '琉璃默认玻璃；其余 6 套可自由切换，布局与尺寸保持一致。',
            style: TextStyle(fontSize: 11.5, color: t.ink3),
          ),
        ),
      ],
    );
  }
}

class _CircleButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _CircleButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: t.xbtnBg,
            shape: BoxShape.circle,
            border: t.xbtnBorder.a > 0
                ? Border.all(color: t.xbtnBorder, width: 1)
                : null,
            boxShadow: t.isGlass ? t.xbtnShadow : null,
          ),
          child: Icon(icon, size: 20, color: t.ink),
        ),
      ),
    );
  }
}

class _OptionTile extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _OptionTile({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
          decoration: BoxDecoration(
            color: selected ? t.soft : t.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected ? t.primary : t.line,
              width: selected ? 2 : 1,
            ),
            boxShadow: t.isGlass ? t.shadowCard : null,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 22, color: selected ? t.primary : t.ink2),
              const SizedBox(height: 6),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected ? t.primary : t.ink2,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ThemeCard extends StatelessWidget {
  final String id;
  final AppTokens previewTokens;
  final bool selected;
  final VoidCallback onTap;
  final bool compact;
  final _HomePreviewData? data;

  const _ThemeCard({
    required this.id,
    required this.previewTokens,
    required this.selected,
    required this.onTap,
    required this.compact,
    this.data,
  });

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final name = AppTokens.themeName(id);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: t.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: selected ? t.primary : t.line,
              width: selected ? 2 : 1,
            ),
            boxShadow: t.isGlass ? t.shadowCard : null,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (compact)
                Expanded(
                  child: _MiniHomePreview(
                    tokens: previewTokens,
                    data: data,
                    wide: false,
                  ),
                )
              else
                SizedBox(
                  height: 164,
                  width: double.infinity,
                  child: _MiniHomePreview(
                    tokens: previewTokens,
                    data: data,
                    wide: true,
                  ),
                ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      color: previewTokens.primary,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: previewTokens.line,
                        width: 1,
                      ),
                    ),
                  ),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: compact ? 13.5 : 14,
                        fontWeight: FontWeight.w700,
                        color: t.ink,
                      ),
                    ),
                  ),
                  if (id == 'glass')
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: Text(
                        '玻璃基准',
                        style: TextStyle(
                          fontSize: 10.5,
                          color: t.ink3,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  if (selected)
                    Container(
                      width: 20,
                      height: 20,
                      decoration: BoxDecoration(
                        color: t.primary,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.check,
                        size: 13,
                        color: t.onPrimary,
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HomePreviewData {
  final Map<String, double> summary;
  final List<Transaction> transactions;
  final Map<int, Category> categories;
  final String monthLabel;

  const _HomePreviewData({
    required this.summary,
    required this.transactions,
    required this.categories,
    required this.monthLabel,
  });
}

/// 主题卡中的首页预览：按对应主题令牌渲染真实首页布局与用户本月数据。
class _MiniHomePreview extends StatelessWidget {
  final AppTokens tokens;
  final _HomePreviewData? data;
  final bool wide;

  const _MiniHomePreview({
    required this.tokens,
    this.data,
    this.wide = false,
  });

  @override
  Widget build(BuildContext context) {
    final canvasWidth = wide ? 360.0 : 170.0;
    final canvasHeight = wide ? 164.0 : 220.0;
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: ClipRect(
        child: FittedBox(
          fit: BoxFit.cover,
          alignment: Alignment.topCenter,
          child: SizedBox(
            width: canvasWidth,
            height: canvasHeight,
            child: _HomePreviewCanvas(
              tokens: tokens,
              data: data,
              wide: wide,
            ),
          ),
        ),
      ),
    );
  }
}

class _HomePreviewCanvas extends StatelessWidget {
  final AppTokens tokens;
  final _HomePreviewData? data;
  final bool wide;

  const _HomePreviewCanvas({
    required this.tokens,
    required this.data,
    required this.wide,
  });

  @override
  Widget build(BuildContext context) {
    final t = tokens;
    final bgColors =
        t.bgGradient.length > 1 ? t.bgGradient : <Color>[t.bg, t.bg];
    return Stack(
      fit: StackFit.expand,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: bgColors,
            ),
          ),
        ),
        if (t.bgGlows.isNotEmpty)
          Positioned(
            top: -34,
            right: -24,
            width: 120,
            height: 100,
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    t.bgGlows.first,
                    t.bgGlows.first.withValues(alpha: 0),
                  ],
                ),
              ),
            ),
          ),
        if (t.bgGlows.length > 1)
          Positioned(
            bottom: -40,
            left: -30,
            width: 130,
            height: 120,
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    t.bgGlows[1],
                    t.bgGlows[1].withValues(alpha: 0),
                  ],
                ),
              ),
            ),
          ),
        Padding(
          padding: EdgeInsets.all(wide ? 10 : 8),
          child: wide ? _buildWide(t) : _buildCompact(t),
        ),
      ],
    );
  }

  Widget _buildHeader(AppTokens t) {
    return Row(
      children: [
        Text(
          'Chihiro',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w800,
            color: t.ink,
            letterSpacing: -0.2,
            height: 1.0,
          ),
        ),
        const Spacer(),
        Icon(Icons.search, size: 10, color: t.ink2),
        const SizedBox(width: 4),
        Icon(Icons.filter_list, size: 10, color: t.ink2),
      ],
    );
  }

  Widget _buildCompact(AppTokens t) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildHeader(t),
        const SizedBox(height: 5),
        _buildHero(t),
        const SizedBox(height: 5),
        Expanded(child: _buildTransactions(t, maxRows: 3)),
        const SizedBox(height: 4),
        _buildMiniDock(t),
      ],
    );
  }

  Widget _buildWide(AppTokens t) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          flex: 5,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildHeader(t),
              const SizedBox(height: 5),
              _buildHero(t),
              const Spacer(),
              _buildMiniDock(t),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          flex: 6,
          child: _buildTransactions(t, maxRows: 4),
        ),
      ],
    );
  }

  Widget _buildHero(AppTokens t) {
    final summary = data?.summary ?? const <String, double>{};
    final income = summary['income'] ?? 0;
    final expense = summary['expense'] ?? 0;
    final balance = summary['balance'] ?? 0;
    final heroColors = t.heroColors.length >= 2
        ? t.heroColors
        : <Color>[t.heroColors.first, t.heroColors.first];
    final fg = t.onHero;
    final incomeFg = t.isGlass ? t.incomeInk : fg;
    final expenseFg = t.isGlass ? t.expenseInk : fg;

    return Container(
      padding: const EdgeInsets.fromLTRB(9, 7, 9, 7),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: heroColors,
        ),
        borderRadius: BorderRadius.circular(12),
        border: t.isGlass ? Border.all(color: t.heroBorder, width: 1) : null,
        boxShadow: t.isGlass ? t.heroShadow : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '本月结余',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 8,
                    fontWeight: FontWeight.w600,
                    color: fg.withValues(alpha: 0.78),
                    height: 1.1,
                  ),
                ),
              ),
              Text(
                data?.monthLabel ?? '本月',
                style: TextStyle(
                  fontSize: 6.5,
                  color: fg.withValues(alpha: 0.65),
                  height: 1.1,
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              '¥${NumberUtils.formatCurrency(balance)}',
              maxLines: 1,
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w800,
                color: fg,
                height: 1.05,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          const SizedBox(height: 5),
          Row(
            children: [
              Expanded(
                child: Row(
                  children: [
                    Container(
                      width: 4,
                      height: 4,
                      decoration: BoxDecoration(
                        color: t.income,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 3),
                    Expanded(
                      child: Text(
                        '收 ${NumberUtils.formatCurrency(income)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 7.5,
                          fontWeight: FontWeight.w600,
                          color: incomeFg,
                          height: 1.1,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Row(
                  children: [
                    Container(
                      width: 4,
                      height: 4,
                      decoration: BoxDecoration(
                        color: t.expense,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 3),
                    Expanded(
                      child: Text(
                        '支 ${NumberUtils.formatCurrency(expense)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 7.5,
                          fontWeight: FontWeight.w600,
                          color: expenseFg,
                          height: 1.1,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTransactions(AppTokens t, {required int maxRows}) {
    final txs = data?.transactions ?? const <Transaction>[];
    final rows = txs.take(maxRows).toList();
    final cardColors = t.isGlass && t.cardGradient.isNotEmpty
        ? t.cardGradient
        : <Color>[t.cardColor, t.cardColor];

    return Container(
      padding: const EdgeInsets.fromLTRB(7, 6, 7, 4),
      decoration: BoxDecoration(
        color: t.isGlass ? null : t.cardColor,
        gradient: t.isGlass
            ? LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: cardColors,
              )
            : null,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: t.isGlass ? t.cardBorder : t.line,
          width: 1,
        ),
        boxShadow: t.isGlass ? t.cardShadow : t.shadowCard,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text(
                '流水',
                style: TextStyle(
                  fontSize: 8,
                  fontWeight: FontWeight.w700,
                  color: t.ink,
                  height: 1.1,
                ),
              ),
              const Spacer(),
              Text(
                data?.monthLabel ?? '',
                style: TextStyle(
                  fontSize: 6.5,
                  color: t.ink3,
                  height: 1.1,
                ),
              ),
            ],
          ),
          const SizedBox(height: 3),
          Expanded(
            child: rows.isEmpty
                ? Center(
                    child: Text(
                      data == null ? '加载中…' : '本月暂无记录',
                      style: TextStyle(fontSize: 7.5, color: t.ink3),
                    ),
                  )
                : ListView.separated(
                    padding: EdgeInsets.zero,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: rows.length,
                    separatorBuilder: (_, __) => Container(
                      height: 0.5,
                      color: t.line,
                    ),
                    itemBuilder: (_, index) =>
                        _buildTransactionRow(t, rows[index]),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildTransactionRow(AppTokens t, Transaction tx) {
    final category = data?.categories[tx.categoryId];
    final isIncome = tx.type == 'income';
    final icon = category?.icon ?? (isIncome ? '💰' : '💸');
    final name = category?.name ??
        tx.categoryNote ??
        (isIncome ? '收入' : '支出');

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2.5),
      child: Row(
        children: [
          Container(
            width: 17,
            height: 17,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: t.soft,
              borderRadius: BorderRadius.circular(5),
            ),
            child: Text(
              icon,
              style: const TextStyle(fontSize: 8.5, height: 1.0),
            ),
          ),
          const SizedBox(width: 5),
          Expanded(
            child: Text(
              name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 7.5,
                fontWeight: FontWeight.w600,
                color: t.ink,
                height: 1.1,
              ),
            ),
          ),
          const SizedBox(width: 4),
          Text(
            '${isIncome ? '+' : '-'}${NumberUtils.formatCurrency(tx.amount)}',
            maxLines: 1,
            style: TextStyle(
              fontSize: 7.5,
              fontWeight: FontWeight.w700,
              color: isIncome ? t.incomeInk : t.expenseInk,
              height: 1.1,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMiniDock(AppTokens t) {
    return Container(
      height: 16,
      decoration: BoxDecoration(
        color: t.isGlass ? t.surface.withValues(alpha: 0.55) : t.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: t.isGlass ? t.cardBorder : t.line,
          width: 0.5,
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          Icon(Icons.home_rounded, size: 9, color: t.primary),
          Icon(Icons.bar_chart_rounded, size: 8, color: t.ink3),
          Icon(Icons.calendar_today_rounded, size: 8, color: t.ink3),
          Icon(Icons.check_circle_outline, size: 8, color: t.ink3),
          Icon(Icons.person_outline, size: 8, color: t.ink3),
        ],
      ),
    );
  }
}

class _MaterialTile extends StatelessWidget {
  final String label;
  final String caption;
  final bool selected;
  final Widget preview;
  final VoidCallback onTap;

  const _MaterialTile({
    required this.label,
    required this.caption,
    required this.selected,
    required this.preview,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: selected ? t.soft : t.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected ? t.primary : t.line,
              width: selected ? 2 : 1,
            ),
            boxShadow: t.isGlass ? t.shadowCard : null,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(height: 46, width: double.infinity, child: preview),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      label,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: selected ? t.primary : t.ink,
                      ),
                    ),
                  ),
                  if (selected)
                    Icon(Icons.check_circle, size: 18, color: t.primary),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                caption,
                style: TextStyle(fontSize: 11, color: t.ink3),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MaterialPreview extends StatelessWidget {
  final bool isGlass;
  final AppTokens tokens;

  const _MaterialPreview({required this.isGlass, required this.tokens});

  @override
  Widget build(BuildContext context) {
    final t = tokens;
    final bgColors = isGlass && t.bgGradient.length > 1
        ? t.bgGradient
        : <Color>[t.bg, t.bg];
    final cardColors = isGlass && t.cardGradient.isNotEmpty
        ? t.cardGradient
        : <Color>[t.cardColor, t.cardColor];

    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: bgColors,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: cardColors,
              ),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: isGlass ? t.cardBorder : t.line,
                width: 1,
              ),
              boxShadow: isGlass ? t.cardShadow : const [],
            ),
            child: Row(
              children: [
                const SizedBox(width: 8),
                Container(
                  width: 18,
                  height: 5,
                  decoration: BoxDecoration(
                    color: t.primary,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
                const SizedBox(width: 5),
                Container(
                  width: 28,
                  height: 5,
                  decoration: BoxDecoration(
                    color: t.ink.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
