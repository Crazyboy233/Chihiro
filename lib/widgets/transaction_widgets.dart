import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../constants/app_tokens.dart';
import '../constants/icons.dart';
import '../models/category.dart';
import '../models/transaction.dart';
import '../providers/book_provider.dart';
import '../providers/category_provider.dart';
import '../providers/transaction_provider.dart';
import '../services/database_service.dart';
import '../utils/date_utils.dart' as qx;
import '../utils/number_utils.dart';
import '../screens/transaction/add_transaction_screen.dart';
import 'app_icon.dart';
import 'app_ui.dart';

String formatSignedMoney(Transaction tx) {
  final sign = tx.type == 'income' ? '+' : '-';
  return '$sign¥${NumberUtils.formatThousands(tx.amount)}';
}

String transactionNote(Transaction tx) {
  final parts = <String>[];
  if (tx.categoryNote != null && tx.categoryNote!.trim().isNotEmpty) {
    parts.add(tx.categoryNote!.trim());
  }
  if (tx.note != null && tx.note!.trim().isNotEmpty) {
    parts.add(tx.note!.trim());
  }
  return parts.join(' · ');
}

/// 单条流水行：图标方块 + 分类名 + 备注 + 金额 + 浅灰 ›
class TransactionRow extends StatelessWidget {
  final Transaction transaction;
  final Category? category;
  final VoidCallback? onTap;
  final EdgeInsets padding;

  const TransactionRow({
    super.key,
    required this.transaction,
    this.category,
    this.onTap,
    this.padding = const EdgeInsets.symmetric(vertical: 7),
  });

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final isIncome = transaction.type == 'income';
    final catName = category?.name ?? '未分类';
    final note = transactionNote(transaction);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: padding,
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
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    catName,
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      color: t.ink,
                    ),
                  ),
                  if (note.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        note,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 11.5, color: t.ink3),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              formatSignedMoney(transaction),
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.2,
                fontFeatures: const [FontFeature.tabularFigures()],
                color: isIncome ? t.income : t.expense,
              ),
            ),
            const SizedBox(width: 6),
            AppIcon(
              AppIcons.chevRight,
              size: 13,
              color: t.ink3.withValues(alpha: 0.45),
              strokeWidth: 2,
            ),
          ],
        ),
      ),
    );
  }
}

/// 交易详情底部抽屉
Future<void> showTransactionDetailSheet(
  BuildContext context,
  Transaction transaction,
) async {
  final categoryProvider = context.read<CategoryProvider>();
  final bookProvider = context.read<BookProvider>();
  await showAppSheet<void>(
    context: context,
    builder: (sheetCtx) {
      final t = sheetCtx.tokens;
      final category = categoryProvider.getCategoryById(transaction.categoryId);
      final isIncome = transaction.type == 'income';
      final date = qx.DateUtils.parseDate(transaction.date);
      final bookName = bookProvider.currentBook?.name ?? '当前账本';
      String createdTime = '—';
      try {
        final c = DateTime.parse(transaction.createdAt);
        createdTime = '${c.hour.toString().padLeft(2, '0')}:${c.minute.toString().padLeft(2, '0')}';
      } catch (_) {}
      final catNote = transaction.categoryNote?.trim();
      final note = transaction.note?.trim();
      return AppSheet(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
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
                      AppIcons.categoryIconName(category?.name ?? '其他'),
                      size: 25,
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
                        category?.name ?? '未分类',
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w800,
                          color: t.ink,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${date.year}年${date.month}月${date.day}日 · $bookName',
                        style: TextStyle(fontSize: 11.5, color: t.ink3),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                formatSignedMoney(transaction),
                maxLines: 1,
                style: TextStyle(
                  fontSize: 34,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.8,
                  fontFeatures: const [FontFeature.tabularFigures()],
                  color: isIncome ? t.income : t.expense,
                ),
              ),
            ),
            const SizedBox(height: 14),
            _sheetRow(sheetCtx, '分类备注', (catNote == null || catNote.isEmpty) ? '—' : catNote),
            _sheetRow(sheetCtx, '备注', (note == null || note.isEmpty) ? '—' : note),
            _sheetRow(sheetCtx, '记录时间', createdTime),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: () async {
                      final ok = await showAppConfirm(
                        sheetCtx,
                        title: '删除记录',
                        message: '确定删除这笔 ${category?.name ?? ''} 记录吗？删除后无法恢复。',
                        confirmLabel: '删除',
                        danger: true,
                      );
                      if (!ok) return;
                      if (transaction.id != null) {
                        await sheetCtx
                            .read<TransactionProvider>()
                            .deleteTransaction(transaction.id!);
                      }
                      if (sheetCtx.mounted) Navigator.pop(sheetCtx);
                    },
                    child: Container(
                      height: 46,
                      decoration: BoxDecoration(
                        color: t.surface2,
                        borderRadius: BorderRadius.circular(15),
                        border: Border.all(color: t.line),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        '删除',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: t.error,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: GestureDetector(
                    onTap: () {
                      Navigator.pop(sheetCtx);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => AddTransactionScreen(transaction: transaction),
                        ),
                      );
                    },
                    child: Container(
                      height: 46,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: t.fabColors.length >= 2
                              ? t.fabColors
                              : [t.primary, t.deep],
                        ),
                        borderRadius: BorderRadius.circular(15),
                        boxShadow: t.btnShadow,
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        '编辑记录',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: t.onPrimary,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    },
  );
}

Widget _sheetRow(BuildContext context, String label, String value) {
  final t = context.tokens;
  return Container(
    padding: const EdgeInsets.symmetric(vertical: 11),
    decoration: BoxDecoration(
      border: Border(top: BorderSide(color: t.line2)),
    ),
    child: Row(
      children: [
        Text(
          label,
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: t.ink3),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.right,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: t.ink),
          ),
        ),
      ],
    ),
  );
}

/// 筛选抽屉：分类 4 列 chips 单选（默认全部）。返回 -1 表示全部，null 表示取消。
Future<int?> showCategoryFilterSheet(
  BuildContext context, {
  required List<Category> categories,
  required int? selectedCategoryId,
  String subtitle = '仅筛选下方流水，本月结余不变',
}) {
  return showAppSheet<int>(
    context: context,
    builder: (sheetCtx) {
      return _FilterSheetBody(
        categories: categories,
        initialId: selectedCategoryId,
        subtitle: subtitle,
      );
    },
  );
}

class _FilterSheetBody extends StatefulWidget {
  final List<Category> categories;
  final int? initialId;
  final String subtitle;

  const _FilterSheetBody({
    required this.categories,
    required this.initialId,
    required this.subtitle,
  });

  @override
  State<_FilterSheetBody> createState() => _FilterSheetBodyState();
}

class _FilterSheetBodyState extends State<_FilterSheetBody> {
  int? _selected;

  @override
  void initState() {
    super.initState();
    _selected = widget.initialId;
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final items = widget.categories;
    return AppSheet(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                '筛选',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.4,
                  color: t.ink,
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  widget.subtitle,
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: t.ink3),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            '分类',
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: t.ink2),
          ),
          const SizedBox(height: 8),
          ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(context).size.height * 0.42,
            ),
            child: GridView.builder(
              shrinkWrap: true,
              padding: EdgeInsets.zero,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 4,
                mainAxisExtent: 32,
                mainAxisSpacing: 6,
                crossAxisSpacing: 6,
              ),
              itemCount: items.length + 1,
              itemBuilder: (context, index) {
                if (index == 0) {
                  return _chip(context, '全部', _selected == null, () {
                    setState(() => _selected = null);
                  });
                }
                final c = items[index - 1];
                final on = _selected == c.id;
                return _chip(context, c.name, on, () {
                  setState(() => _selected = c.id);
                });
              },
            ),
          ),
          const SizedBox(height: 14),
          PrimaryButton(
            label: '确定',
            onTap: () => Navigator.pop(context, _selected ?? -1),
          ),
        ],
      ),
    );
  }

  Widget _chip(BuildContext context, String label, bool on, VoidCallback onTap) {
    final t = context.tokens;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 32,
        padding: const EdgeInsets.symmetric(horizontal: 4),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: on ? t.soft : t.surface2,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: on ? t.primary : t.line),
        ),
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: on ? FontWeight.w800 : FontWeight.w600,
            color: on ? t.primary : t.ink2,
          ),
        ),
      ),
    );
  }
}

/// 分类查找工具
Category? findCategory(CategoryProvider provider, int id) =>
    provider.getCategoryById(id);

/// 仅在需要刷新时使用
Future<List<Transaction>> fetchAllTransactions() async {
  return DatabaseService.instance.getTransactions();
}
