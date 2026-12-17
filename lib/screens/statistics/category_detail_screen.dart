import 'package:flutter/material.dart';

import '../../constants/app_tokens.dart';
import '../../constants/icons.dart';
import '../../models/category.dart';
import '../../models/transaction.dart';
import '../../services/database_service.dart';
import '../../utils/date_utils.dart' as qx;
import '../../utils/number_utils.dart';
import '../../widgets/app_icon.dart';
import '../../widgets/app_ui.dart';
import '../../widgets/transaction_widgets.dart';
import 'package:provider/provider.dart';
import '../../providers/category_provider.dart';

class CategoryDetailScreen extends StatefulWidget {
  final Category category;
  final String type;
  final DateTime dateRangeStart;
  final DateTime dateRangeEnd;
  final String? periodTitle;

  const CategoryDetailScreen({
    super.key,
    required this.category,
    required this.type,
    required this.dateRangeStart,
    required this.dateRangeEnd,
    this.periodTitle,
  });

  @override
  State<CategoryDetailScreen> createState() => _CategoryDetailScreenState();
}

class _CategoryDetailScreenState extends State<CategoryDetailScreen> {
  List<Transaction> _transactions = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (mounted) setState(() => _loading = true);
    try {
      final list = await DatabaseService.instance.getTransactions(
        startDate: widget.dateRangeStart,
        endDate: widget.dateRangeEnd,
        categoryId: widget.category.id,
      );
      if (mounted) {
        setState(() {
          _transactions = list.where((t) => t.type == widget.type).toList();
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final cp = context.watch<CategoryProvider>();
    final total = _transactions.fold<double>(0, (sum, e) => sum + e.amount);
    final isIncome = widget.type == 'income';
    final accentInk = isIncome ? t.incomeInk : t.expenseInk;
    final range = widget.periodTitle ??
        '${qx.DateUtils.formatDate(widget.dateRangeStart)} ~ ${qx.DateUtils.formatDate(widget.dateRangeEnd)}';

    return AppPage(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
            child: Row(
              children: [
                AppIconBtn(
                  icon: AppIcons.chevLeft,
                  onTap: () => Navigator.pop(context),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${widget.category.name}明细',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.4,
                          color: t.ink,
                        ),
                      ),
                      Text(
                        range,
                        style: TextStyle(fontSize: 11.5, color: t.ink3),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : RefreshIndicator(
                    onRefresh: _load,
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 30),
                      children: [
                        AppCard(
                          radius: 20,
                          padding: const EdgeInsets.all(14),
                          child: Row(
                            children: [
                              Container(
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  color: t.soft,
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Center(
                                  child: AppIcon(
                                    AppIcons.categoryIconName(widget.category.name),
                                    size: 24,
                                    color: t.primary,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      widget.category.name,
                                      style: TextStyle(
                                        fontSize: 15.5,
                                        fontWeight: FontWeight.w800,
                                        color: t.ink,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '${_transactions.length} 笔记录',
                                      style: TextStyle(fontSize: 11.5, color: t.ink3),
                                    ),
                                  ],
                                ),
                              ),
                              Text(
                                '${isIncome ? '+' : '-'}¥${NumberUtils.formatThousands(total)}',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                  fontFeatures: const [FontFeature.tabularFigures()],
                                  color: accentInk,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        if (_transactions.isEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 80),
                            child: Center(
                              child: Column(
                                children: [
                                  AppIcon(AppIcons.categoryIconName(widget.category.name),
                                      size: 46, color: t.ink3),
                                  const SizedBox(height: 12),
                                  Text('该期间暂无此类流水',
                                      style: TextStyle(fontSize: 13.5, color: t.ink2)),
                                ],
                              ),
                            ),
                          )
                        else
                          ..._buildGroups(context, cp),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildGroups(BuildContext context, CategoryProvider cp) {
    final t = context.tokens;
    final byDay = <DateTime, List<Transaction>>{};
    for (final tx in _transactions) {
      final d = qx.DateUtils.parseDate(tx.date);
      byDay.putIfAbsent(DateTime(d.year, d.month, d.day), () => []).add(tx);
    }
    final days = byDay.keys.toList()..sort((a, b) => b.compareTo(a));
    final widgets = <Widget>[];
    const weekdays = ['周一', '周二', '周三', '周四', '周五', '周六', '周日'];
    for (final day in days) {
      final list = byDay[day]!;
      widgets.add(
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 10, 4, 6),
          child: Text(
            '${day.month}月${day.day}日 ${weekdays[day.weekday - 1]}',
            style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: t.ink2),
          ),
        ),
      );
      widgets.add(
        AppCard(
          radius: 18,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Column(
            children: [
              for (var i = 0; i < list.length; i++) ...[
                if (i > 0) Divider(height: 1, thickness: 1, color: t.line2),
                TransactionRow(
                  transaction: list[i],
                  category: cp.getCategoryById(list[i].categoryId) ?? widget.category,
                  onTap: () async {
                    await showTransactionDetailSheet(context, list[i]);
                    if (mounted) _load();
                  },
                ),
              ],
            ],
          ),
        ),
      );
    }
    return widgets;
  }
}
