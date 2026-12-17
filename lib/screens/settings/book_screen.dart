import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../constants/app_tokens.dart';
import '../../constants/icons.dart';
import '../../models/book.dart';
import '../../providers/account_provider.dart';
import '../../providers/book_provider.dart';
import '../../providers/category_provider.dart';
import '../../providers/transaction_provider.dart';
import '../../widgets/app_icon.dart';
import '../../widgets/app_ui.dart';

class BookScreen extends StatefulWidget {
  const BookScreen({super.key});

  @override
  State<BookScreen> createState() => _BookScreenState();
}

class _BookScreenState extends State<BookScreen> {
  Future<void> _reloadLedgerData() async {
    if (!mounted) return;
    await context.read<CategoryProvider>().loadCategories();
    if (!mounted) return;
    await context.read<TransactionProvider>().loadTransactions();
  }

  Future<void> _switchToBook(Book book) async {
    final ok = await showAppConfirm(
      context,
      title: '切换账本',
      message: '切换到「${book.name}」后将加载该账本的账单数据。',
      confirmLabel: '切换',
    );
    if (!ok || !mounted) return;
    try {
      await context.read<BookProvider>().switchBook(book.id);
      await _reloadLedgerData();
      if (mounted) _toast('已切换到 ${book.name}');
    } catch (e) {
      if (mounted) _toast('切换失败: $e', error: true);
    }
  }

  Future<void> _createBook() async {
    final accountId = context.read<AccountProvider>().currentAccount?.id;
    if (accountId == null) return;
    final name = await showAppInputDialog(
      context,
      title: '新建账本',
      label: '账本名称',
      hint: '如：旅行记账、家庭开支...',
      confirmLabel: '创建',
    );
    if (name == null || !mounted) return;
    try {
      await context.read<BookProvider>().createBook(accountId, name);
      if (mounted) _toast('账本「$name」已创建');
    } catch (e) {
      if (mounted) _toast('$e', error: true);
    }
  }

  Future<void> _renameBook(Book book) async {
    final name = await showAppInputDialog(
      context,
      title: '重命名账本',
      label: '新名称',
      initialValue: book.name,
      confirmLabel: '确认',
    );
    if (name == null || !mounted) return;
    try {
      await context.read<BookProvider>().renameBook(book.id, name);
      if (mounted) _toast('已重命名');
    } catch (e) {
      if (mounted) _toast('$e', error: true);
    }
  }

  Future<void> _deleteBook(Book book) async {
    final accountId = context.read<AccountProvider>().currentAccount?.id;
    if (accountId == null) return;
    final ok = await showAppConfirm(
      context,
      title: '删除账本',
      message: '确定要删除「${book.name}」吗？\n该账本下的所有数据将被永久删除，无法恢复。',
      confirmLabel: '删除',
      danger: true,
    );
    if (!ok || !mounted) return;
    final bp = context.read<BookProvider>();
    try {
      await bp.deleteBook(book.id, accountId);
      if (bp.currentBook != null) {
        await bp.switchBook(bp.currentBook!.id);
      }
      await _reloadLedgerData();
      if (mounted) _toast('「${book.name}」已删除');
    } catch (e) {
      if (mounted) _toast('$e', error: true);
    }
  }

  void _toast(String msg, {bool error = false}) {
    final t = context.tokens;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(msg),
          backgroundColor: error ? t.error : t.ink,
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final bp = context.watch<BookProvider>();
    final currentId = bp.currentBook?.id;
    final books = bp.books;

    return AppPage(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
            child: Row(
              children: [
                AppIconBtn(icon: AppIcons.chevLeft, onTap: () => Navigator.pop(context)),
                const SizedBox(width: 10),
                Text(
                  '账本管理',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.4,
                    color: t.ink,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 40),
              children: [
                AppCard(
                  radius: 22,
                  padding: const EdgeInsets.symmetric(horizontal: 13),
                  child: Column(
                    children: [
                      for (var i = 0; i < books.length; i++) ...[
                        if (i > 0) Divider(height: 1, thickness: 1, color: t.line2),
                        _bookRow(context, books[i], books[i].id == currentId, books.length > 1),
                      ],
                      if (books.isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 20),
                          child: Text('暂无账本', style: TextStyle(fontSize: 13, color: t.ink3)),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                AppCard(
                  radius: 20,
                  padding: const EdgeInsets.symmetric(horizontal: 13),
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: _createBook,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Row(
                        children: [
                          Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: t.soft,
                              borderRadius: BorderRadius.circular(11),
                            ),
                            child: Center(
                              child: AppIcon(AppIcons.plus, size: 17, color: t.primary),
                            ),
                          ),
                          const SizedBox(width: 11),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('新建账本',
                                    style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w700,
                                        color: t.ink)),
                                Text('创建一个新的独立账本',
                                    style: TextStyle(fontSize: 11.5, color: t.ink3)),
                              ],
                            ),
                          ),
                          AppIcon(AppIcons.chevRight, size: 15, color: t.ink3, strokeWidth: 2),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Center(
                  child: Text(
                    '每个账本拥有独立的账单数据\n可在账本间切换，数据互不影响',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 11.5, color: t.ink3, height: 1.6),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _bookRow(BuildContext context, Book book, bool isCurrent, bool canDelete) {
    final t = context.tokens;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          GestureDetector(
            onTap: isCurrent ? null : () => _switchToBook(book),
            behavior: HitTestBehavior.opaque,
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: isCurrent ? t.incomeSoft : t.soft,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Center(
                    child: AppIcon(
                      AppIcons.book,
                      size: 18,
                      color: isCurrent ? t.incomeInk : t.primary,
                    ),
                  ),
                ),
                const SizedBox(width: 11),
                ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: MediaQuery.of(context).size.width - 180,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Flexible(
                            child: Text(
                              book.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 14.5,
                                fontWeight: isCurrent ? FontWeight.w800 : FontWeight.w600,
                                color: t.ink,
                              ),
                            ),
                          ),
                          if (isCurrent) ...[
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: t.soft,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                '当前',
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
                      const SizedBox(height: 2),
                      Text(
                        isCurrent ? '当前使用中' : '点击切换',
                        style: TextStyle(fontSize: 11, color: t.ink3),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const Spacer(),
          GestureDetector(
            onTap: () => _renameBook(book),
            behavior: HitTestBehavior.opaque,
            child: Padding(
              padding: const EdgeInsets.all(5),
              child: AppIcon(AppIcons.pen, size: 16, color: t.ink2),
            ),
          ),
          if (canDelete)
            GestureDetector(
              onTap: () => _deleteBook(book),
              behavior: HitTestBehavior.opaque,
              child: Padding(
                padding: const EdgeInsets.all(5),
                child: AppIcon(AppIcons.x, size: 15, color: t.error, strokeWidth: 2),
              ),
            ),
        ],
      ),
    );
  }
}
