import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../constants/app_tokens.dart';
import '../../constants/icons.dart';
import '../../models/category.dart';
import '../../models/transaction.dart';
import '../../providers/category_provider.dart';
import '../../providers/transaction_provider.dart';
import '../../utils/date_utils.dart' as qx;
import '../../widgets/app_background.dart';
import '../../widgets/app_icon.dart';
import '../../widgets/app_ui.dart';

class AddTransactionScreen extends StatefulWidget {
  final Transaction? transaction;

  const AddTransactionScreen({super.key, this.transaction});

  bool get isEditing => transaction != null;

  @override
  State<AddTransactionScreen> createState() => _AddTransactionScreenState();
}

class _AddTransactionScreenState extends State<AddTransactionScreen> {
  late String _type;
  int? _selectedCategoryId;
  final _amountController = TextEditingController();
  final _categoryNoteController = TextEditingController();
  final _noteController = TextEditingController();
  final _categoryScrollController = ScrollController();
  late DateTime _selectedDate;

  @override
  void initState() {
    super.initState();
    if (widget.transaction != null) {
      final tx = widget.transaction!;
      _type = tx.type;
      _amountController.text = tx.amount == tx.amount.roundToDouble()
          ? tx.amount.toStringAsFixed(2)
          : tx.amount.toString();
      _categoryNoteController.text = tx.categoryNote ?? '';
      _noteController.text = tx.note ?? '';
      _selectedDate = qx.DateUtils.parseDate(tx.date);
      _selectedCategoryId = tx.categoryId;
    } else {
      _type = 'expense';
      _selectedDate = qx.DateUtils.getBeijingTime();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _ensureSelectedCategory();
      });
    }
  }

  void _ensureSelectedCategory() {
    final cp = context.read<CategoryProvider>();
    final categories = _type == 'income' ? cp.incomeCategories : cp.expenseCategories;
    if (categories.isEmpty) return;
    if (_selectedCategoryId == null ||
        !categories.any((c) => c.id == _selectedCategoryId)) {
      setState(() => _selectedCategoryId = categories.first.id);
    }
  }

  void _resetCategoryScroll() {
    if (_categoryScrollController.hasClients) {
      _categoryScrollController.jumpTo(0);
    }
  }

  @override
  void dispose() {
    _amountController.dispose();
    _categoryNoteController.dispose();
    _noteController.dispose();
    _categoryScrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Scaffold(
      backgroundColor: Colors.transparent,
      resizeToAvoidBottomInset: true,
      body: AppBackground(
        child: SafeArea(
          child: Consumer<CategoryProvider>(
            builder: (context, cp, _) {
              final categories = _type == 'income'
                  ? cp.incomeCategories
                  : cp.expenseCategories;
              if (!cp.isLoading &&
                  categories.isNotEmpty &&
                  (_selectedCategoryId == null ||
                      !categories.any((c) => c.id == _selectedCategoryId))) {
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (mounted) _ensureSelectedCategory();
                });
              }
              return Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
                    child: Row(
                      children: [
                        AppXButton(onTap: () => Navigator.pop(context)),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            widget.isEditing ? '编辑记录' : '记一笔',
                            style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.5,
                              color: t.ink,
                            ),
                          ),
                        ),
                        if (widget.isEditing)
                          GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: _deleteTransaction,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                              child: Text(
                                '删除',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: t.error,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(16, 2, 16, 8),
                      child: Column(
                        children: [
                          _buildTypeToggle(context),
                          const SizedBox(height: 10),
                          _buildAmountRow(context),
                          const SizedBox(height: 6),
                          _buildCategoryCard(context, cp, categories),
                          const SizedBox(height: 10),
                          _buildDetailCard(context),
                        ],
                      ),
                    ),
                  ),
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      16,
                      10,
                      16,
                      16 + MediaQuery.of(context).padding.bottom * 0.4,
                    ),
                    child: PrimaryButton(
                      label: widget.isEditing ? '保存修改' : '保存',
                      onTap: _saveTransaction,
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildTypeToggle(BuildContext context) {
    final t = context.tokens;
    final isIncome = _type == 'income';
    return Center(
      child: Container(
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: t.togBg,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _typeBtn(context, '支出', !isIncome, () {
              if (_type == 'expense') return;
              setState(() {
                _type = 'expense';
                _selectedCategoryId = null;
              });
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted) {
                  _resetCategoryScroll();
                  _ensureSelectedCategory();
                }
              });
            }),
            _typeBtn(context, '收入', isIncome, () {
              if (_type == 'income') return;
              setState(() {
                _type = 'income';
                _selectedCategoryId = null;
              });
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted) {
                  _resetCategoryScroll();
                  _ensureSelectedCategory();
                }
              });
            }),
          ],
        ),
      ),
    );
  }

  Widget _typeBtn(BuildContext context, String label, bool on, VoidCallback onTap) {
    final t = context.tokens;
    final activeColor = _type == 'income' ? t.incomeInk : t.expenseInk;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 7),
        decoration: BoxDecoration(
          color: on ? t.segOnBg : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
          boxShadow: on
              ? [
                  BoxShadow(
                    color: t.ink.withValues(alpha: 0.14),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ]
              : null,
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: on ? FontWeight.w800 : FontWeight.w600,
            color: on ? activeColor : t.ink2,
          ),
        ),
      ),
    );
  }

  Widget _buildAmountRow(BuildContext context) {
    final t = context.tokens;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Text(
            '¥',
            style: TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.w700,
              color: t.ink3,
            ),
          ),
          const SizedBox(width: 4),
          SizedBox(
            width: 210,
            child: TextField(
              controller: _amountController,
              autofocus: !widget.isEditing,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              textAlign: TextAlign.center,
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
              ],
              style: TextStyle(
                fontSize: 42,
                height: 1.12,
                fontWeight: FontWeight.w800,
                letterSpacing: -1,
                fontFeatures: const [FontFeature.tabularFigures()],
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
                hintText: '0.00',
                hintStyle: TextStyle(
                  fontSize: 42,
                  height: 1.12,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -1,
                  color: t.ink3,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryCard(
    BuildContext context,
    CategoryProvider cp,
    List<Category> categories,
  ) {
    final t = context.tokens;
    return AppCard(
      radius: 20,
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(2, 0, 2, 7),
            child: Row(
              children: [
                AppIcon(AppIcons.drag, size: 14, color: t.ink3, strokeWidth: 2.2),
                const SizedBox(width: 5),
                Text(
                  '长按分类可拖拽调整顺序',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                    color: t.ink3,
                  ),
                ),
              ],
            ),
          ),
          if (cp.isLoading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 30),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (categories.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Center(
                child: Text('没有可用的分类',
                    style: TextStyle(fontSize: 13, color: t.ink2)),
              ),
            )
          else
            _buildCategoryGrid(context, categories, cp),
        ],
      ),
    );
  }

  Widget _buildCategoryGrid(
    BuildContext context,
    List<Category> categories,
    CategoryProvider cp,
  ) {
    const columns = 5;
    const visibleRows = 4;
    const tileExtent = 72.0;
    const spacing = 6.0;
    final rowCount = (categories.length / columns).ceil();
    final visibleRowCount = rowCount < visibleRows ? rowCount : visibleRows;
    final height = visibleRowCount * tileExtent + (visibleRowCount - 1) * spacing;
    final scrollable = rowCount > visibleRows;
    final grid = GridView.builder(
      controller: _categoryScrollController,
      shrinkWrap: !scrollable,
      physics: scrollable
          ? const ClampingScrollPhysics()
          : const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.zero,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: columns,
        mainAxisSpacing: spacing,
        crossAxisSpacing: spacing,
        mainAxisExtent: tileExtent,
      ),
      itemCount: categories.length,
      itemBuilder: (context, index) {
        return _buildCategoryTile(
          context,
          category: categories[index],
          index: index,
          cp: cp,
        );
      },
    );
    if (!scrollable) {
      return SizedBox(height: height, child: grid);
    }
    return SizedBox(
      height: height,
      child: Scrollbar(
        controller: _categoryScrollController,
        thumbVisibility: true,
        radius: const Radius.circular(999),
        thickness: 4,
        child: grid,
      ),
    );
  }

  Widget _buildCategoryTile(
    BuildContext context, {
    required Category category,
    required int index,
    required CategoryProvider cp,
  }) {
    final t = context.tokens;
    final isSelected = category.id == _selectedCategoryId;
    final content = AnimatedContainer(
      duration: const Duration(milliseconds: 140),
      decoration: BoxDecoration(
        color: isSelected ? t.soft : Colors.transparent,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(
          color: isSelected ? t.primary : Colors.transparent,
          width: 1.5,
        ),
      ),
      padding: const EdgeInsets.fromLTRB(2, 6, 2, 6),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: isSelected ? t.surface : t.surface2,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Center(
              child: AppIcon(
                AppIcons.categoryIconName(category.name),
                size: 19,
                color: t.primary,
              ),
            ),
          ),
          const SizedBox(height: 3),
          Text(
            category.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 10.8,
              height: 1.1,
              fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
              color: isSelected ? t.primary : t.ink2,
            ),
          ),
        ],
      ),
    );

    return LongPressDraggable<int>(
      data: index,
      dragAnchorStrategy: pointerDragAnchorStrategy,
      feedback: Transform.scale(
        scale: 1.12,
        child: Material(
          color: Colors.transparent,
          child: SizedBox(width: 60, height: 72, child: content),
        ),
      ),
      childWhenDragging: Opacity(opacity: 0.35, child: content),
      onDragStarted: () => HapticFeedback.selectionClick(),
      child: DragTarget<int>(
        onWillAcceptWithDetails: (details) => details.data != index,
        onAcceptWithDetails: (details) async {
          await cp.reorderCategories(details.data, index, _type);
        },
        builder: (context, candidateData, rejectedData) {
          final hovering = candidateData.isNotEmpty;
          return GestureDetector(
            onTap: () => setState(() => _selectedCategoryId = category.id),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 140),
              decoration: hovering
                  ? BoxDecoration(
                      borderRadius: BorderRadius.circular(13),
                      border: Border.all(color: t.primary.withValues(alpha: 0.5)),
                    )
                  : null,
              child: content,
            ),
          );
        },
      ),
    );
  }

  Widget _buildDetailCard(BuildContext context) {
    final t = context.tokens;
    return AppCard(
      radius: 20,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: Column(
        children: [
          _detailRow(
            context,
            icon: AppIcons.pen,
            label: '分类备注',
            child: TextField(
              controller: _categoryNoteController,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: t.ink,
              ),
              decoration: InputDecoration(
                isDense: true,
                filled: false,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                disabledBorder: InputBorder.none,
                contentPadding: const EdgeInsets.only(top: 1),
                hintText: '可选',
                hintStyle: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: t.ink3,
                ),
              ),
            ),
          ),
          Divider(height: 1, thickness: 1, color: t.line2),
          _detailRow(
            context,
            icon: AppIcons.navCal,
            label: '日期',
            trailing: AppIcon(AppIcons.chevRight, size: 15, color: t.ink3, strokeWidth: 2.1),
            onTap: _selectDate,
            child: Text(
              qx.DateUtils.formatDate(_selectedDate),
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                fontFeatures: const [FontFeature.tabularFigures()],
                color: t.ink,
              ),
            ),
          ),
          Divider(height: 1, thickness: 1, color: t.line2),
          _detailRow(
            context,
            icon: AppIcons.pen,
            label: '备注',
            child: TextField(
              controller: _noteController,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: t.ink,
              ),
              decoration: InputDecoration(
                isDense: true,
                filled: false,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                disabledBorder: InputBorder.none,
                contentPadding: const EdgeInsets.only(top: 1),
                hintText: '可选',
                hintStyle: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: t.ink3,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _detailRow(
    BuildContext context, {
    required String icon,
    required String label,
    required Widget child,
    Widget? trailing,
    VoidCallback? onTap,
  }) {
    final t = context.tokens;
    final row = Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: t.surface2,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Center(child: AppIcon(icon, size: 16, color: t.ink2)),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.2,
                    color: t.ink3,
                  ),
                ),
                const SizedBox(height: 1),
                child,
              ],
            ),
          ),
          if (trailing != null) ...[const SizedBox(width: 8), trailing],
        ],
      ),
    );
    if (onTap == null) return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: row,
    );
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: row,
      ),
    );
  }

  Future<void> _selectDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: qx.DateUtils.getBeijingTime(),
    );
    if (picked != null && mounted) {
      setState(() => _selectedDate = picked);
    }
  }

  Future<void> _deleteTransaction() async {
    final tx = widget.transaction;
    if (tx == null) return;
    final ok = await showAppConfirm(
      context,
      title: '删除记录',
      message: '确定删除这笔记录吗？删除后无法恢复。',
      confirmLabel: '删除',
      danger: true,
    );
    if (!ok || !mounted) return;
    if (tx.id != null) {
      await context.read<TransactionProvider>().deleteTransaction(tx.id!);
    }
    if (mounted) Navigator.pop(context);
  }

  Future<void> _saveTransaction() async {
    final t = context.tokens;
    if (_selectedCategoryId == null) {
      _toast('请选择分类', t.error);
      return;
    }
    final amount = double.tryParse(_amountController.text.trim());
    if (amount == null || amount <= 0) {
      _toast('请输入有效金额', t.error);
      return;
    }
    final dateStr = qx.DateUtils.formatDate(_selectedDate);
    final now = qx.DateUtils.getCurrentTimestamp();
    final provider = context.read<TransactionProvider>();
    if (widget.transaction != null) {
      final updated = widget.transaction!.copyWith(
        type: _type,
        categoryId: _selectedCategoryId!,
        amount: amount,
        date: dateStr,
        categoryNote: _categoryNoteController.text.trim(),
        note: _noteController.text.trim(),
        updatedAt: now,
      );
      await provider.updateTransaction(updated);
    } else {
      final tx = Transaction(
        type: _type,
        categoryId: _selectedCategoryId!,
        amount: amount,
        date: dateStr,
        categoryNote: _categoryNoteController.text.trim(),
        note: _noteController.text.trim(),
        createdAt: now,
        updatedAt: now,
      );
      await provider.addTransaction(tx);
    }
    if (mounted) Navigator.pop(context);
  }

  void _toast(String msg, Color color) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(msg),
          backgroundColor: color,
          behavior: SnackBarBehavior.floating,
        ),
      );
  }
}
