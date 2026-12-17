import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../constants/app_tokens.dart';
import '../../constants/icons.dart';
import '../../widgets/app_icon.dart';
import '../../widgets/app_ui.dart';
import '../../utils/data_backup.dart';
import '../../providers/account_provider.dart';
import '../../providers/book_provider.dart';
import '../../providers/transaction_provider.dart';
import '../../providers/habit_provider.dart';
import '../../providers/category_provider.dart';

class DataManagementScreen extends StatefulWidget {
  const DataManagementScreen({super.key});

  @override
  State<DataManagementScreen> createState() => _DataManagementScreenState();
}

class _DataManagementScreenState extends State<DataManagementScreen> {
  String? _backupPath;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadBackupPath();
  }

  Future<void> _loadBackupPath() async {
    final path = await DataBackup.getBackupDirectoryPath();
    if (mounted) setState(() => _backupPath = path);
  }

  void _showMsg(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), duration: const Duration(seconds: 5)),
    );
  }

  // ========== 导出当前账本 ==========
  Future<void> _exportBook() async {
    final bp = context.read<BookProvider>();
    final currentBook = bp.currentBook;
    if (currentBook == null) { _showMsg('没有活跃账本'); return; }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('导出当前账本'),
        content: Text('将「${currentBook.name}」的数据导出为 JSON 文件。\n\n文件将保存在 Download/ChihiroBackup 目录。'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('取消')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('导出')),
        ],
      ),
    );
    if (confirmed != true) return;

    setState(() => _isLoading = true);
    try {
      final path = await DataBackup.exportBook(currentBook.id, currentBook.name);
      if (mounted) _showMsg('导出成功！\n$path');
      await _loadBackupPath();
    } catch (e) {
      if (mounted) _showMsg('导出失败: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // ========== 导出整个账号 ==========
  Future<void> _exportAccount() async {
    final ap = context.read<AccountProvider>();
    final bp = context.read<BookProvider>();
    final account = ap.currentAccount;
    if (account == null) { _showMsg('未登录'); return; }

    final books = bp.books;
    if (books.isEmpty) { _showMsg('当前账号下没有账本'); return; }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('导出整个账号'),
        content: Text('将账号「${account.username}」下 ${books.length} 个账本的全部数据导出为一个 JSON 文件。'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('取消')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('导出')),
        ],
      ),
    );
    if (confirmed != true) return;

    setState(() => _isLoading = true);
    try {
      final bookMetas = books.map((b) => {'id': b.id, 'name': b.name}).toList();
      final path = await DataBackup.exportAccount(
        accountName: account.username, accountId: account.id, bookMetas: bookMetas,
      );
      if (mounted) _showMsg('导出成功！\n$path');
      await _loadBackupPath();
    } catch (e) {
      if (mounted) _showMsg('导出失败: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // ========== 共享导入检查（同名账本阻止） ==========
  Future<void> _checkAndImport(String filePath) async {
    final bp = context.read<BookProvider>();
    final ap = context.read<AccountProvider>();

    final backupType = await DataBackup.detectBackupType(filePath);
    final backupName = await DataBackup.getBackupBookName(filePath);

    // 同名账本：阻止导入
    if (backupType == 'book' && backupName != null && backupName == bp.currentBook?.name) {
      await showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('无法导入'),
          content: Text('备份文件来自当前账本「$backupName」。\n\n直接导入会导致账单重复，无法执行。\n\n请先新建一个空账本，切换过去后再导入。'),
          actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('我知道了'))],
        ),
      );
      return;
    }

    // 确认对话框
    String title;
    String confirmMsg;
    if (backupType == 'account') {
      title = '账号级备份导入';
      confirmMsg = '这是一个整个账号的备份文件。\n\n将为每个账本创建独立账本并导入数据。\n当前账号已有 ${bp.books.length} 个账本。\n\n📄 $filePath';
    } else if (backupType == 'book') {
      title = '账本级备份导入';
      confirmMsg = '将以「追加合并」模式导入到当前账本「${bp.currentBook!.name}」中。\n\n📄 $filePath';
    } else {
      title = '旧版备份导入';
      confirmMsg = '旧版备份（将导入到当前账本）。\n\n📄 $filePath';
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(confirmMsg),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('取消')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('开始导入')),
        ],
      ),
    );
    if (confirmed != true) return;

    String result;
    if (backupType == 'account') {
      result = await DataBackup.importAccountBackup(
        filePath,
        currentAccountId: ap.currentAccount!.id,
        currentBookId: bp.currentBook!.id,
        createBook: (name) async {
          final book = await bp.createBook(ap.currentAccount!.id, name);
          return book.id;
        },
      );
    } else {
      result = await DataBackup.importFromFile(
        filePath,
        currentAccountId: ap.currentAccount!.id,
        currentBookId: bp.currentBook!.id,
        onBooksChanged: () async {},
      );
    }

    await context.read<CategoryProvider>().loadCategories();
    await context.read<TransactionProvider>().loadTransactions();
    if (mounted) await context.read<HabitProvider>().loadGoals();
    if (mounted) _showMsg('导入成功！\n$result');
  }

  // ========== 从手机选择文件导入 ==========
  Future<void> _doImportFromPicker() async {
    final ap = context.read<AccountProvider>();
    final bp = context.read<BookProvider>();
    if (ap.currentAccount == null || bp.currentBook == null) {
      _showMsg('请先登录并选择账本'); return;
    }

    setState(() => _isLoading = true);
    final selected = await DataBackup.pickBackupFile();
    if (mounted) setState(() => _isLoading = false);
    if (selected == null) return;

    setState(() => _isLoading = true);
    try {
      await _checkAndImport(selected);
      if (mounted) await _loadBackupPath();
    } catch (e) {
      if (mounted) _showMsg('导入失败: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // ========== 从备份目录选择导入 ==========
  Future<void> _showBackupListAndImport() async {
    final files = await DataBackup.listBackupFiles();
    if (files.isEmpty) { _showMsg('当前目录下没有备份文件'); return; }

    if (!mounted) return;
    final selected = await showDialog<String?>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('选择备份文件'),
        content: SizedBox(
          width: double.maxFinite, height: 300,
          child: ListView.builder(
            itemCount: files.length,
            itemBuilder: (context, index) {
              final file = files[index];
              final stat = file.statSync();
              return ListTile(
                title: Text(file.path.split('/').last, style: const TextStyle(fontSize: 13)),
                subtitle: Text('${(stat.size / 1024).toStringAsFixed(1)} KB'),
                onTap: () => Navigator.pop(ctx, file.path),
                trailing: IconButton(
                  icon: Icon(Icons.delete, color: context.tokens.ink3, size: 20),
                  onPressed: () async {
                    await DataBackup.deleteBackupFile(file.path);
                    if (mounted) Navigator.pop(ctx, null);
                    setState(() {});
                  },
                ),
              );
            },
          ),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx, null), child: const Text('取消'))],
      ),
    );
    if (selected == null) return;

    setState(() => _isLoading = true);
    try {
      await _checkAndImport(selected);
      if (mounted) await _loadBackupPath();
    } catch (e) {
      if (mounted) _showMsg('导入失败: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // ========== 手动输入路径导入 ==========
  Future<void> _doImportFromPath() async {
    final defaultDir = _backupPath ?? await DataBackup.getBackupDirectoryPath();
    final controller = TextEditingController(text: '$defaultDir/chihiro_backup_yyyy-mm-dd.json');
    if (!mounted) return;
    final selected = await showDialog<String?>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('手动输入路径'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('提示：导入为「追加合并」模式，不会删除当前任何数据。',
                style: TextStyle(color: context.tokens.income, fontSize: 13)),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              decoration: const InputDecoration(border: OutlineInputBorder(), labelText: '文件完整路径'),
              minLines: 2, maxLines: 4,
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, null), child: const Text('取消')),
          TextButton(onPressed: () => Navigator.pop(ctx, controller.text.trim()), child: const Text('导入')),
        ],
      ),
    );
    if (selected == null || selected.isEmpty) return;

    setState(() => _isLoading = true);
    try {
      await _checkAndImport(selected);
      if (mounted) await _loadBackupPath();
    } catch (e) {
      if (mounted) _showMsg('导入失败: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // ============================================================
  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final bp = context.watch<BookProvider>();
    final ap = context.watch<AccountProvider>();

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
                  '数据管理',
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
            child: _isLoading
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        CircularProgressIndicator(color: t.primary),
                        const SizedBox(height: 12),
                        Text('正在处理，请稍候...', style: TextStyle(color: t.ink2)),
                      ],
                    ),
                  )
                : ListView(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
                    children: [
                      const AppSectionLabel('导出', padding: EdgeInsets.fromLTRB(6, 0, 6, 6)),
                      AppCard(
                        radius: 20,
                        padding: const EdgeInsets.symmetric(horizontal: 13),
                        child: Column(
                          children: [
                            _buildListTile(
                              AppIcons.db,
                              '导出当前账本',
                              bp.currentBook != null
                                  ? '导出「${bp.currentBook!.name}」的数据'
                                  : '导出当前账本数据',
                              _exportBook,
                            ),
                            Divider(height: 1, thickness: 1, color: t.line2),
                            _buildListTile(
                              AppIcons.navUser,
                              '导出整个账号',
                              ap.currentAccount != null
                                  ? '导出「${ap.currentAccount!.username}」下全部 ${bp.books.length} 个账本'
                                  : '导出所有账本数据',
                              _exportAccount,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      const AppSectionLabel('导入', padding: EdgeInsets.fromLTRB(6, 0, 6, 6)),
                      AppCard(
                        radius: 20,
                        padding: const EdgeInsets.symmetric(horizontal: 13),
                        child: Column(
                          children: [
                            _buildListTile(
                              AppIcons.doc,
                              '从手机选择文件导入',
                              '自动识别账本 / 账号备份（推荐）',
                              _doImportFromPicker,
                              highlight: true,
                            ),
                            Divider(height: 1, thickness: 1, color: t.line2),
                            _buildListTile(
                              AppIcons.book,
                              '从备份目录选择',
                              '扫描当前备份目录下的文件',
                              _showBackupListAndImport,
                            ),
                            Divider(height: 1, thickness: 1, color: t.line2),
                            _buildListTile(
                              AppIcons.pen,
                              '手动输入路径导入',
                              '已知文件完整路径时使用',
                              _doImportFromPath,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      const AppSectionLabel('备份文件位置', padding: EdgeInsets.fromLTRB(6, 0, 6, 6)),
                      AppCard(
                        radius: 20,
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '文件保存在公共 Download 目录下，在文件管理器中直接可见：',
                              style: TextStyle(fontSize: 13, color: t.ink2, height: 1.5),
                            ),
                            const SizedBox(height: 10),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                              decoration: BoxDecoration(
                                color: t.surface2,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: t.line),
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      _backupPath ?? '/storage/emulated/0/Download/ChihiroBackup',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontFamily: 'monospace',
                                        color: t.ink,
                                      ),
                                    ),
                                  ),
                                  GestureDetector(
                                    onTap: () async {
                                      final path = _backupPath ??
                                          await DataBackup.getBackupDirectoryPath();
                                      await Clipboard.setData(ClipboardData(text: path));
                                      if (mounted) _showMsg('路径已复制');
                                    },
                                    child: Padding(
                                      padding: const EdgeInsets.all(4),
                                      child: AppIcon(AppIcons.doc, size: 17, color: t.ink2),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 10),
                            Container(
                              padding: const EdgeInsets.all(11),
                              decoration: BoxDecoration(
                                color: t.expenseSoft,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                '请勿修改导出文件的文件名，否则导入时将无法通过账本名判断是否为当前账本的备份。',
                                style: TextStyle(fontSize: 12, color: t.expenseInk, height: 1.5),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Container(
                              padding: const EdgeInsets.all(11),
                              decoration: BoxDecoration(
                                color: t.soft,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                '换机提示：在旧手机上导出备份 → 通过微信 / QQ / 蓝牙等把文件发送到新手机 → 新手机安装 Chihiro → 在新手机上点「从手机选择文件导入」即可。',
                                style: TextStyle(fontSize: 12, color: t.deep, height: 1.5),
                              ),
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

  Widget _buildListTile(
    String icon,
    String title,
    String subtitle,
    VoidCallback onTap, {
    bool highlight = false,
  }) {
    final t = context.tokens;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 9),
        child: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: highlight ? t.incomeSoft : t.soft,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Center(
                child: AppIcon(
                  icon,
                  size: 17,
                  color: highlight ? t.incomeInk : t.primary,
                ),
              ),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: highlight ? t.incomeInk : t.ink,
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    subtitle,
                    style: TextStyle(fontSize: 11.5, color: t.ink3),
                  ),
                ],
              ),
            ),
            AppIcon(AppIcons.chevRight, size: 15, color: t.ink3, strokeWidth: 2),
          ],
        ),
      ),
    );
  }
}
