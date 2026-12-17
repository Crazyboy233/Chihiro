import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../constants/app_tokens.dart';
import '../../constants/icons.dart';
import '../../models/account.dart';
import '../../providers/account_provider.dart';
import '../../providers/book_provider.dart';
import '../../providers/category_provider.dart';
import '../../providers/habit_provider.dart';
import '../../providers/transaction_provider.dart';
import '../../utils/db_helper.dart';
import '../../widgets/app_icon.dart';
import '../../widgets/app_ui.dart';
import '../auth/login_screen.dart';

class AccountScreen extends StatefulWidget {
  const AccountScreen({super.key});

  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  Future<void> _reloadAll() async {
    if (!mounted) return;
    final ap = context.read<AccountProvider>();
    final account = ap.currentAccount;
    if (account == null) return;
    final bp = context.read<BookProvider>();
    await bp.loadBooks(account.id);
    if (bp.currentBook != null) {
      await bp.switchBook(bp.currentBook!.id);
    }
    await DBHelper.instance.setActiveAccount(account.id);
    if (!mounted) return;
    await context.read<CategoryProvider>().loadCategories();
    await context.read<TransactionProvider>().loadTransactions();
    await context.read<HabitProvider>().loadGoals();
  }

  Future<void> _switchTo(Account account) async {
    final ok = await showAppConfirm(
      context,
      title: '切换账号',
      message: '切换到「${account.username}」后将加载该账号下的数据。确定切换吗？',
      confirmLabel: '切换',
    );
    if (!ok || !mounted) return;
    final ap = context.read<AccountProvider>();
    try {
      await ap.switchAccount(account.id);
      await _reloadAll();
      if (mounted) _toast('已切换到 ${account.username}');
    } catch (e) {
      if (mounted) _toast('切换失败: $e', error: true);
    }
  }

  Future<void> _addAccount() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
    );
    if (!mounted) return;
    final ap = context.read<AccountProvider>();
    await ap.refresh();
    await _reloadAll();
  }

  Future<void> _deleteAccount(Account account, bool isCurrent) async {
    final ok = await showAppConfirm(
      context,
      title: '删除账号',
      message: isCurrent
          ? '确定删除当前账号「${account.username}」吗？\n该账号下的所有账本、日程与打卡数据将被永久删除。'
          : '确定删除账号「${account.username}」吗？数据将被永久删除，无法恢复。',
      confirmLabel: '删除',
      danger: true,
    );
    if (!ok || !mounted) return;
    final ap = context.read<AccountProvider>();
    try {
      await ap.deleteAccount(account.id);
      if (!mounted) return;
      if (!ap.isLoggedIn) {
        Navigator.popUntil(context, (r) => r.isFirst);
        return;
      }
      await _reloadAll();
      if (mounted) _toast('账号已删除');
    } catch (e) {
      if (mounted) _toast('删除失败: $e', error: true);
    }
  }

  Future<void> _logout() async {
    final ok = await showAppConfirm(
      context,
      title: '退出登录',
      message: '退出后需要重新输入用户名登录，本地数据会保留。',
      confirmLabel: '退出',
    );
    if (!ok || !mounted) return;
    await context.read<AccountProvider>().logout();
    if (mounted) Navigator.popUntil(context, (r) => r.isFirst);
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
    final current = ap.currentAccount;
    final accounts = ap.accounts;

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
                Text(
                  '账号管理',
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
                if (current != null)
                  AppCard(
                    radius: 22,
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Container(
                          width: 52,
                          height: 52,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: t.fabColors.length >= 2
                                  ? t.fabColors
                                  : [t.primary, t.deep],
                            ),
                            borderRadius: BorderRadius.circular(17),
                          ),
                          child: Text(
                            current.username.isEmpty
                                ? 'C'
                                : current.username.characters.first.toUpperCase(),
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              color: t.onPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                current.username,
                                style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                  color: t.ink,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                '当前登录 · 创建于 ${_fmt(current.createdAt)}',
                                style: TextStyle(fontSize: 11.5, color: t.ink3),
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
                const SizedBox(height: 14),
                const AppSectionLabel('所有账号', padding: EdgeInsets.fromLTRB(6, 0, 6, 6)),
                AppCard(
                  radius: 20,
                  padding: const EdgeInsets.symmetric(horizontal: 13),
                  child: Column(
                    children: [
                      for (var i = 0; i < accounts.length; i++) ...[
                        if (i > 0) Divider(height: 1, thickness: 1, color: t.line2),
                        _accountRow(context, accounts[i], current?.id == accounts[i].id),
                      ],
                      if (accounts.isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 18),
                          child: Text('暂无账号',
                              style: TextStyle(fontSize: 13, color: t.ink3)),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                AppCard(
                  radius: 20,
                  padding: const EdgeInsets.symmetric(horizontal: 13),
                  child: _actionRow(
                    context,
                    icon: AppIcons.userPlus,
                    title: '添加新账号',
                    sub: '注册一个新账号（仅需用户名）',
                    onTap: _addAccount,
                  ),
                ),
                const SizedBox(height: 22),
                GestureDetector(
                  onTap: _logout,
                  child: Container(
                    height: 48,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: t.surface2,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: t.line),
                    ),
                    child: Text(
                      '退出登录',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: t.error,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Center(
                  child: Text(
                    '本地账号 · 数据保存在本机 · 不涉及联网',
                    style: TextStyle(fontSize: 11.5, color: t.ink3),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _accountRow(BuildContext context, Account account, bool isCurrent) {
    final t = context.tokens;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: isCurrent ? null : () => _switchTo(account),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 9),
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
                child: AppIcon(
                  isCurrent ? AppIcons.navCheck : AppIcons.navUser,
                  size: 17,
                  color: t.primary,
                ),
              ),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Text(
                account.username,
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: isCurrent ? FontWeight.w800 : FontWeight.w600,
                  color: t.ink,
                ),
              ),
            ),
            if (!isCurrent)
              Padding(
                padding: const EdgeInsets.only(right: 6),
                child: Text('点击切换',
                    style: TextStyle(fontSize: 11.5, color: t.ink3)),
              ),
            GestureDetector(
              onTap: () => _deleteAccount(account, isCurrent),
              behavior: HitTestBehavior.opaque,
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: AppIcon(AppIcons.x, size: 15, color: t.ink3, strokeWidth: 2),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _actionRow(
    BuildContext context, {
    required String icon,
    required String title,
    String? sub,
    required VoidCallback onTap,
  }) {
    final t = context.tokens;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: t.soft,
                borderRadius: BorderRadius.circular(11),
              ),
              child: Center(child: AppIcon(icon, size: 17, color: t.primary)),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: TextStyle(
                          fontSize: 14, fontWeight: FontWeight.w700, color: t.ink)),
                  if (sub != null)
                    Text(sub, style: TextStyle(fontSize: 11.5, color: t.ink3)),
                ],
              ),
            ),
            AppIcon(AppIcons.chevRight, size: 15, color: t.ink3, strokeWidth: 2),
          ],
        ),
      ),
    );
  }

  String _fmt(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}
