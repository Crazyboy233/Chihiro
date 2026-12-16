import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../constants/app_tokens.dart';
import '../../providers/account_provider.dart';
import '../../providers/book_provider.dart';
import '../../providers/category_provider.dart';
import '../../providers/transaction_provider.dart';
import '../../providers/habit_provider.dart';
import '../../utils/db_helper.dart';
import '../auth/login_screen.dart';

class AccountScreen extends StatefulWidget {
  const AccountScreen({super.key});

  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  @override
  Widget build(BuildContext context) {
    final accountProvider = context.watch<AccountProvider>();
    final currentAccount = accountProvider.currentAccount;
    final accounts = accountProvider.accounts;

    return Scaffold(
      appBar: AppBar(
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          '账号管理',
          style: TextStyle(color: Theme.of(context).colorScheme.onSurface, fontSize: 18, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // 当前账号信息
          if (currentAccount != null) ...[
            _buildCard(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Row(
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        color: context.tokens.primary.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Icon(Icons.person, size: 32, color: context.tokens.primary),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            currentAccount.username,
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                              color: Theme.of(context).colorScheme.onSurface,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '当前登录 · 创建于 ${_formatDate(currentAccount.createdAt)}',
                            style: TextStyle(fontSize: 13, color: context.tokens.ink2),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: context.tokens.primary.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '当前',
                        style: TextStyle(
                          fontSize: 12,
                          color: context.tokens.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
          ],

          // 所有账号列表
          Text(
            '所有账号',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.onSurface),
          ),
          const SizedBox(height: 8),
          _buildCard(
            child: Column(
              children: [
                ...accounts.asMap().entries.map((e) {
                  final isLast = e.key == accounts.length - 1;
                  final isCurrent = currentAccount != null && currentAccount.id == e.value.id;
                  return Column(
                    children: [
                      InkWell(
                        onTap: isCurrent ? null : () => _switchToAccount(e.value.id),
                        borderRadius: BorderRadius.circular(12),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                          child: Row(
                            children: [
                              Icon(
                                isCurrent ? Icons.check_circle : Icons.account_circle_outlined,
                                size: 22,
                                color: isCurrent ? context.tokens.primary : context.tokens.ink2,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  e.value.username,
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: isCurrent ? FontWeight.w600 : FontWeight.normal,
                                    color: Theme.of(context).colorScheme.onSurface,
                                  ),
                                ),
                              ),
                              if (!isCurrent)
                                Text(
                                  '点击切换',
                                  style: TextStyle(fontSize: 12, color: context.tokens.ink2),
                                ),
                            ],
                          ),
                        ),
                      ),
                      if (!isLast) const Divider(height: 1),
                    ],
                  );
                }),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // 操作按钮
          _buildCard(
            child: Column(
              children: [
                _buildListTile(
                  icon: Icons.person_add,
                  title: '添加新账号',
                  subtitle: '注册一个新账号',
                  onTap: _addAccount,
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),
          Center(
            child: Text(
              '本地账号 · 数据保存在本地 · 不涉及联网',
              style: TextStyle(fontSize: 12, color: context.tokens.ink2),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _switchToAccount(int accountId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('切换账号'),
        content: const Text('切换后将加载该账号下的数据。确定切换吗？'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('取消')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('切换')),
        ],
      ),
    );
    if (confirmed != true) return;

    final accountProvider = context.read<AccountProvider>();
    final bookProvider = context.read<BookProvider>();
    try {
      await accountProvider.switchAccount(accountId);
      if (mounted) await bookProvider.loadBooks(accountId);
      if (mounted && bookProvider.currentBook != null) {
        await bookProvider.switchBook(bookProvider.currentBook!.id);
      }
      // 初始化账号级数据库（日程、打卡）
      if (mounted) await DBHelper.instance.setActiveAccount(accountId);
      // 切换账号后必须重载所有数据 Provider，否则内存中仍是旧账号数据
      if (mounted) {
        await context.read<CategoryProvider>().loadCategories();
        await context.read<TransactionProvider>().loadTransactions();
        await context.read<HabitProvider>().loadGoals();
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('已切换账号'), duration: Duration(seconds: 1)),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('切换失败: $e')),
        );
      }
    }
  }

  Future<void> _addAccount() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
    );
    if (mounted) {
      final ap = context.read<AccountProvider>();
      await ap.refresh();
      if (ap.currentAccount != null) {
        final bp = context.read<BookProvider>();
        await bp.loadBooks(ap.currentAccount!.id);
        if (bp.currentBook != null) {
          await bp.switchBook(bp.currentBook!.id);
        }
        // 重载所有数据 Provider
        await context.read<CategoryProvider>().loadCategories();
        await context.read<TransactionProvider>().loadTransactions();
        await context.read<HabitProvider>().loadGoals();
      }
    }
  }

  Widget _buildCard({required Widget child}) {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        border: Border.all(color: context.tokens.ink2),
        borderRadius: BorderRadius.circular(12),
      ),
      child: child,
    );
  }

  Widget _buildListTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        child: Row(
          children: [
            Icon(icon, size: 22, color: Theme.of(context).colorScheme.onSurface),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500)),
                  const SizedBox(height: 2),
                  Text(subtitle, style: TextStyle(fontSize: 12, color: context.tokens.ink2)),
                ],
              ),
            ),
            Icon(Icons.chevron_right, color: context.tokens.ink2, size: 22),
          ],
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }
}
