import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../constants/app_tokens.dart';
import '../../constants/icons.dart';
import '../../providers/account_provider.dart';
import '../../providers/book_provider.dart';
import '../../providers/category_provider.dart';
import '../../providers/habit_provider.dart';
import '../../providers/theme_provider.dart';
import '../../providers/transaction_provider.dart';
import '../../utils/db_helper.dart';
import '../../widgets/app_icon.dart';
import '../../widgets/app_ui.dart';
import '../auth/login_screen.dart';
import 'about_screen.dart';
import 'account_screen.dart';
import 'appearance_screen.dart';
import 'book_screen.dart';
import 'changelog_screen.dart';
import 'data_management_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  static const String appVersion = '2.1.0';

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  Future<void> _addAccount() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
    );
    if (!mounted) return;
    final ap = context.read<AccountProvider>();
    await ap.refresh();
    if (ap.currentAccount != null) {
      final bp = context.read<BookProvider>();
      await bp.loadBooks(ap.currentAccount!.id);
      if (bp.currentBook != null) {
        await bp.switchBook(bp.currentBook!.id);
      }
      await DBHelper.instance.setActiveAccount(ap.currentAccount!.id);
      if (!mounted) return;
      await context.read<CategoryProvider>().loadCategories();
      await context.read<TransactionProvider>().loadTransactions();
      await context.read<HabitProvider>().loadGoals();
    }
  }

  Future<void> _changeUsername() async {
    final ap = context.read<AccountProvider>();
    final newName = await showAppInputDialog(
      context,
      title: '修改用户名',
      label: '新用户名',
      initialValue: ap.currentAccount?.username ?? '',
      confirmLabel: '确认',
    );
    if (newName == null || !mounted) return;
    try {
      await ap.changeUsername(newName);
      if (mounted) _toast('用户名已修改');
    } catch (e) {
      if (mounted) _toast('$e'.replaceFirst('Exception: ', ''), error: true);
    }
  }

  Future<void> _createBook() async {
    final ap = context.read<AccountProvider>();
    if (ap.currentAccount == null) return;
    final name = await showAppInputDialog(
      context,
      title: '新建账本',
      label: '账本名称',
      hint: '如：旅行记账、家庭开支...',
      confirmLabel: '创建',
    );
    if (name == null || !mounted) return;
    final bp = context.read<BookProvider>();
    try {
      await bp.createBook(ap.currentAccount!.id, name);
      if (mounted) _toast('账本「$name」已创建');
    } catch (e) {
      if (mounted) _toast('$e', error: true);
    }
  }

  Future<void> _renameBook() async {
    final bp = context.read<BookProvider>();
    final book = bp.currentBook;
    if (book == null) return;
    final name = await showAppInputDialog(
      context,
      title: '重命名账本',
      label: '新名称',
      initialValue: book.name,
      confirmLabel: '确认',
    );
    if (name == null || !mounted) return;
    try {
      await bp.renameBook(book.id, name);
      if (mounted) _toast('已重命名');
    } catch (e) {
      if (mounted) _toast('$e', error: true);
    }
  }

  Future<void> _openAccount() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const AccountScreen()),
    );
    if (mounted) setState(() {});
  }

  Future<void> _openBooks() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const BookScreen()),
    );
    if (mounted) setState(() {});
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
    final ap = context.watch<AccountProvider>();
    final bp = context.watch<BookProvider>();
    final themeProvider = context.watch<ThemeProvider>();
    final account = ap.currentAccount;
    final book = bp.currentBook;
    final platformBrightness = MediaQuery.platformBrightnessOf(context);
    final initial = (account?.username.isNotEmpty == true)
        ? account!.username.characters.first.toUpperCase()
        : 'C';

    return AppPage(
      child: Column(
        children: [
          const AppHeader(title: '我的'),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.only(bottom: 128),
              children: [
                // 资料卡
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                  child: AppCard(
                    radius: 22,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    onTap: _openAccount,
                    child: Row(
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: t.fabColors.length >= 2
                                  ? t.fabColors
                                  : [t.primary, t.deep],
                            ),
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: [
                              BoxShadow(
                                color: t.primary.withValues(alpha: 0.26),
                                blurRadius: 16,
                                offset: const Offset(0, 8),
                              ),
                            ],
                          ),
                          child: Text(
                            initial,
                            style: TextStyle(
                              fontSize: 21,
                              fontWeight: FontWeight.w800,
                              color: t.onPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                account?.username ?? '未登录',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 17.5,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.2,
                                  color: t.ink,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '当前登录 · 账号管理',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w500,
                                  color: t.ink3,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                          decoration: BoxDecoration(
                            color: t.soft,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            '当前',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: t.deep,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const AppSectionLabel('外观'),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 11),
                  child: AppCard(
                    radius: 20,
                    padding: const EdgeInsets.symmetric(horizontal: 13),
                    child: _mrow(
                      context,
                      icon: AppIcons.moon,
                      title: '外观',
                      sub: themeProvider.appearanceLabelFor(platformBrightness),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const AppearanceScreen()),
                      ),
                    ),
                  ),
                ),

                const AppSectionLabel('账号'),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 11),
                  child: AppCard(
                    radius: 20,
                    padding: const EdgeInsets.symmetric(horizontal: 13),
                    child: Column(
                      children: [
                        _mrow(
                          context,
                          icon: AppIcons.pen,
                          title: '修改用户名',
                          onTap: _changeUsername,
                        ),
                        Divider(height: 1, thickness: 1, color: t.line2),
                        _mrow(
                          context,
                          icon: AppIcons.userPlus,
                          title: '添加新账号',
                          onTap: _addAccount,
                        ),
                      ],
                    ),
                  ),
                ),

                const AppSectionLabel('当前账本'),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 11),
                  child: AppCard(
                    radius: 20,
                    padding: const EdgeInsets.symmetric(horizontal: 13),
                    child: Column(
                      children: [
                        _mrow(
                          context,
                          icon: AppIcons.book,
                          iconStyle: _RowIconStyle.green,
                          title: book?.name ?? '未选择账本',
                          sub: '当前使用中',
                          onTap: _openBooks,
                          trailing: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: _renameBook,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  AppIcon(AppIcons.pen, size: 13, color: t.primary),
                                  const SizedBox(width: 4),
                                  Text(
                                    '重命名',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                      color: t.primary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        Divider(height: 1, thickness: 1, color: t.line2),
                        _mrow(
                          context,
                          icon: AppIcons.plus,
                          title: '新建账本',
                          onTap: _createBook,
                        ),
                      ],
                    ),
                  ),
                ),

                const AppSectionLabel('其他'),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 11),
                  child: AppCard(
                    radius: 20,
                    padding: const EdgeInsets.symmetric(horizontal: 13),
                    child: Column(
                      children: [
                        _mrow(
                          context,
                          icon: AppIcons.db,
                          iconStyle: _RowIconStyle.warm,
                          title: '数据管理',
                          sub: '导出、导入、备份文件管理',
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => const DataManagementScreen()),
                          ),
                        ),
                        Divider(height: 1, thickness: 1, color: t.line2),
                        _mrow(
                          context,
                          icon: AppIcons.doc,
                          title: '更新说明',
                          sub: '查看各版本的功能更新',
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => const ChangelogScreen()),
                          ),
                        ),
                        Divider(height: 1, thickness: 1, color: t.line2),
                        _mrow(
                          context,
                          icon: AppIcons.book,
                          title: '说明',
                          sub: '联网情况、数据收集与安全说明',
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => const AboutScreen()),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                Padding(
                  padding: const EdgeInsets.only(top: 14),
                  child: Column(
                    children: [
                      Text(
                        'Chihiro v${SettingsScreen.appVersion}',
                        style: TextStyle(fontSize: 11.5, color: t.ink3),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        account != null ? '本地数据 · ${account.username}' : '本地数据',
                        style: TextStyle(fontSize: 10.5, color: t.ink3),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _mrow(
    BuildContext context, {
    required String icon,
    required String title,
    String? sub,
    VoidCallback? onTap,
    Widget? trailing,
    _RowIconStyle iconStyle = _RowIconStyle.soft,
  }) {
    final t = context.tokens;
    final Color bg;
    final Color fg;
    switch (iconStyle) {
      case _RowIconStyle.green:
        bg = t.incomeSoft;
        fg = t.incomeInk;
        break;
      case _RowIconStyle.warm:
        bg = t.expenseSoft;
        fg = t.expenseInk;
        break;
      case _RowIconStyle.soft:
        bg = t.soft;
        fg = t.primary;
        break;
    }
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: bg,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Center(child: AppIcon(icon, size: 17, color: fg)),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: t.ink,
                    ),
                  ),
                  if (sub != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 1),
                      child: Text(
                        sub,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 11.5, color: t.ink3),
                      ),
                    ),
                ],
              ),
            ),
            if (trailing != null)
              trailing
            else
              Padding(
                padding: const EdgeInsets.only(left: 6),
                child: AppIcon(AppIcons.chevRight, size: 15, color: t.ink3, strokeWidth: 2),
              ),
          ],
        ),
      ),
    );
  }
}

enum _RowIconStyle { soft, green, warm }
