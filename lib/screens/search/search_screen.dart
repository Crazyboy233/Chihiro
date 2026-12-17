import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../constants/app_tokens.dart';
import '../../constants/icons.dart';
import '../../models/transaction.dart';
import '../../providers/category_provider.dart';
import '../../services/database_service.dart';
import '../../utils/date_utils.dart' as qx;
import '../../widgets/app_background.dart';
import '../../widgets/app_icon.dart';
import '../../widgets/app_ui.dart';
import '../../widgets/transaction_widgets.dart';

class SearchScreen extends StatefulWidget {
  /// 首页「更早 ›」进入时预选的月份
  final DateTime? presetMonth;

  const SearchScreen({super.key, this.presetMonth});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _controller = TextEditingController();
  Timer? _debounce;
  List<Transaction> _results = [];
  bool _isLoading = false;
  DateTime? _selectedMonth;

  @override
  void initState() {
    super.initState();
    if (widget.presetMonth != null) {
      _selectedMonth = DateTime(widget.presetMonth!.year, widget.presetMonth!.month, 1);
    }
    _controller.addListener(_onChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) => _search());
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.removeListener(_onChanged);
    _controller.dispose();
    super.dispose();
  }

  void _onChanged() {
    _debounce?.cancel();
    if (mounted) setState(() {});
    _debounce = Timer(const Duration(milliseconds: 300), _search);
  }

  Future<void> _search() async {
    final keyword = _controller.text.trim();
    if (keyword.isEmpty && _selectedMonth == null) {
      if (mounted) {
        setState(() {
          _results = [];
          _isLoading = false;
        });
      }
      return;
    }
    if (mounted) setState(() => _isLoading = true);
    try {
      List<Transaction> list;
      if (keyword.isNotEmpty) {
        list = await DatabaseService.instance.searchTransactions(keyword);
      } else {
        final m = _selectedMonth!;
        list = await DatabaseService.instance.getTransactions(
          startDate: DateTime(m.year, m.month, 1),
          endDate: DateTime(m.year, m.month + 1, 0, 23, 59, 59),
        );
      }
      if (mounted) {
        setState(() {
          _results = list;
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  List<DateTime> _months() {
    final now = qx.DateUtils.getBeijingTime();
    final list = <DateTime>[];
    for (var i = 0; i < 12; i++) {
      list.add(DateTime(now.year, now.month - i, 1));
    }
    if (_selectedMonth != null && !list.any((m) => _sameMonth(m, _selectedMonth!))) {
      list.add(_selectedMonth!);
      list.sort((a, b) => b.compareTo(a));
    }
    return list;
  }

  bool _sameMonth(DateTime a, DateTime b) => a.year == b.year && a.month == b.month;

  List<Transaction> get _filtered {
    if (_selectedMonth == null) return _results;
    return _results.where((tx) {
      final d = qx.DateUtils.parseDate(tx.date);
      return _sameMonth(d, _selectedMonth!);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final cp = context.watch<CategoryProvider>();
    final filtered = _filtered;
    final keyword = _controller.text.trim();
    final showHint = keyword.isEmpty && _selectedMonth == null;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: AppBackground(
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 6, 20, 12),
                child: Row(
                  children: [
                    AppIconBtn(
                      icon: AppIcons.chevLeft,
                      onTap: () => Navigator.pop(context),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Container(
                        height: 40,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        decoration: BoxDecoration(
                          color: t.isGlass ? t.xbtnBg : t.surface,
                          borderRadius: BorderRadius.circular(14),
                          border: !t.isGlass && t.cardBorder.a > 0
                              ? Border.all(color: t.cardBorder)
                              : null,
                          boxShadow: t.isGlass ? t.xbtnShadow : t.shadowCard,
                        ),
                        child: Row(
                          children: [
                            AppIcon(AppIcons.searchIcon, size: 17, color: t.ink3),
                            const SizedBox(width: 8),
                            Expanded(
                              child: TextField(
                                controller: _controller,
                                autofocus: widget.presetMonth == null,
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                  color: t.ink,
                                ),
                                decoration: InputDecoration(
                                  isDense: true,
                                  border: InputBorder.none,
                                  enabledBorder: InputBorder.none,
                                  focusedBorder: InputBorder.none,
                                  disabledBorder: InputBorder.none,
                                  filled: false,
                                  contentPadding: EdgeInsets.zero,
                                  hintText: '搜索分类 / 备注 / 金额',
                                  hintStyle: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w500,
                                    color: t.ink3,
                                  ),
                                ),
                              ),
                            ),
                            if (_controller.text.isNotEmpty)
                              GestureDetector(
                                onTap: () => _controller.clear(),
                                child: AppIcon(AppIcons.x, size: 15, color: t.ink3),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(
                height: 34,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  children: [
                    _monthChip(context, '全部', _selectedMonth == null, () {
                      setState(() => _selectedMonth = null);
                      _search();
                    }),
                    ..._months().map((m) {
                      return _monthChip(
                        context,
                        '${m.year}年${m.month}月',
                        _selectedMonth != null && _sameMonth(_selectedMonth!, m),
                        () {
                          setState(() => _selectedMonth = m);
                          _search();
                        },
                      );
                    }),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              if (!showHint)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 2),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      '跨月检索 · 命中 ${filtered.length} 笔 · 点任意结果可编辑',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: t.ink3,
                      ),
                    ),
                  ),
                ),
              Expanded(
                child: _isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : showHint
                        ? Center(
                            child: Padding(
                              padding: const EdgeInsets.only(bottom: 80),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  AppIcon(AppIcons.searchIcon, size: 46, color: t.ink3),
                                  const SizedBox(height: 12),
                                  Text(
                                    '输入关键字搜索全部历史记录',
                                    style: TextStyle(fontSize: 13.5, color: t.ink2),
                                  ),
                                ],
                              ),
                            ),
                          )
                        : filtered.isEmpty
                            ? Center(
                                child: Padding(
                                  padding: const EdgeInsets.only(bottom: 80),
                                  child: Text(
                                    '没有找到相关记录',
                                    style: TextStyle(fontSize: 13.5, color: t.ink2),
                                  ),
                                ),
                              )
                            : ListView(
                                padding: const EdgeInsets.fromLTRB(16, 2, 16, 40),
                                children: _buildGroups(context, filtered, cp),
                              ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _monthChip(BuildContext context, String label, bool on, VoidCallback onTap) {
    final t = context.tokens;
    return Padding(
      padding: const EdgeInsets.only(right: 7),
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          height: 28,
          padding: const EdgeInsets.symmetric(horizontal: 11),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: on ? t.soft : t.surface,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: on ? t.primary : t.line),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: on ? FontWeight.w800 : FontWeight.w600,
              color: on ? t.primary : t.ink2,
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _buildGroups(
    BuildContext context,
    List<Transaction> list,
    CategoryProvider cp,
  ) {
    final t = context.tokens;
    final now = qx.DateUtils.getBeijingTime();
    final byMonth = <String, List<Transaction>>{};
    for (final tx in list) {
      final d = qx.DateUtils.parseDate(tx.date);
      final key = '${d.year}-${d.month.toString().padLeft(2, '0')}';
      byMonth.putIfAbsent(key, () => []).add(tx);
    }
    final keys = byMonth.keys.toList()..sort((a, b) => b.compareTo(a));
    final widgets = <Widget>[];
    for (final key in keys) {
      final txs = byMonth[key]!;
      final first = qx.DateUtils.parseDate(txs.first.date);
      final isCurrent = first.year == now.year && first.month == now.month;
      widgets.add(
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 12, 4, 2),
          child: Row(
            children: [
              Text(
                '${first.year}年${first.month}月',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.2,
                  color: t.ink,
                ),
              ),
              const Spacer(),
              Text(
                isCurrent ? '本月' : '更早',
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: t.ink3),
              ),
            ],
          ),
        ),
      );
      final byDay = <DateTime, List<Transaction>>{};
      for (final tx in txs) {
        final d = qx.DateUtils.parseDate(tx.date);
        byDay.putIfAbsent(DateTime(d.year, d.month, d.day), () => []).add(tx);
      }
      final days = byDay.keys.toList()..sort((a, b) => b.compareTo(a));
      for (final day in days) {
        final dayTxs = byDay[day]!;
        widgets.add(
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 10, 4, 6),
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
              ],
            ),
          ),
        );
        widgets.add(
          AppCard(
            radius: 18,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Column(
              children: [
                for (var i = 0; i < dayTxs.length; i++) ...[
                  if (i > 0) Divider(height: 1, thickness: 1, color: t.line2),
                  TransactionRow(
                    transaction: dayTxs[i],
                    category: cp.getCategoryById(dayTxs[i].categoryId),
                    onTap: () async {
                      await showTransactionDetailSheet(context, dayTxs[i]);
                      if (mounted) _search();
                    },
                  ),
                ],
              ],
            ),
          ),
        );
      }
    }
    return widgets;
  }

  String _weekday(DateTime d) {
    const names = ['周一', '周二', '周三', '周四', '周五', '周六', '周日'];
    return names[d.weekday - 1];
  }
}
