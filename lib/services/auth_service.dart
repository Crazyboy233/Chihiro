import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/account.dart';
import 'book_service.dart';

class AuthService {
  static final AuthService instance = AuthService._();
  AuthService._();

  static const _prefsKey = 'chihiro_accounts';
  static const _activeKey = 'chihiro_active_account';

  int? _currentAccountId;
  List<Account>? _accounts;

  // ------- 初始化 & 读取 -------
  Future<void> _load() async {
    if (_accounts != null) return;
    final prefs = await SharedPreferences.getInstance();
    final json = prefs.getString(_prefsKey);
    if (json != null && json.isNotEmpty) {
      final list = (jsonDecode(json) as List).cast<Map<String, dynamic>>();
      _accounts = list.map((e) => Account.fromJson(Map<String, dynamic>.from(e))).toList();
    } else {
      _accounts = [];
    }
    _currentAccountId = prefs.getInt(_activeKey);
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    final json = jsonEncode(_accounts!.map((a) => a.toJson()).toList());
    await prefs.setString(_prefsKey, json);
    if (_currentAccountId != null) {
      await prefs.setInt(_activeKey, _currentAccountId!);
    }
  }

  int get _nextId {
    // 从 prefs 中读取并递增 nextId
    // 用同步方式处理：先检查 _accounts 最大 id + 1
    int maxId = 0;
    for (final a in _accounts!) {
      if (a.id > maxId) maxId = a.id;
    }
    return maxId + 1;
  }

  // ------- 公开 API -------

  /// 获取所有账号列表
  Future<List<Account>> getAccounts() async {
    await _load();
    return List.unmodifiable(_accounts!);
  }

  /// 当前活跃账号
  Future<Account?> getCurrentAccount() async {
    await _load();
    if (_currentAccountId == null) return null;
    try {
      return _accounts!.firstWhere((a) => a.id == _currentAccountId);
    } catch (_) {
      return null;
    }
  }

  /// 注册新账号。成功返回新 Account，失败抛异常
  Future<Account> register(String username) async {
    await _load();
    final name = username.trim();
    if (name.isEmpty) throw Exception('用户名不能为空');
    // 用户名精确匹配查重（大小写敏感）
    if (_accounts!.any((a) => a.username == name)) {
      throw Exception('用户名已存在');
    }

    final account = Account(
      id: _nextId,
      username: name,
      createdAt: DateTime.now(),
    );
    _accounts!.add(account);
    await _save();

    // 为该账号创建默认账本
    await BookService.instance.createBook(account.id, '${username.trim()}的账本');
    return account;
  }

  /// 登录。本地免验证，仅按用户名精确匹配（大小写敏感）
  Future<Account> login(String username) async {
    await _load();
    try {
      final account = _accounts!.firstWhere(
        (a) => a.username == username.trim(),
      );
      _currentAccountId = account.id;
      await _save();
      return account;
    } catch (_) {
      throw Exception('用户名不存在');
    }
  }

  /// 切换账号
  Future<void> switchAccount(int accountId) async {
    await _load();
    final exists = _accounts!.any((a) => a.id == accountId);
    if (!exists) throw Exception('账号不存在');
    _currentAccountId = accountId;
    await _save();
  }

  /// 退出登录（清空活跃账号）
  Future<void> logout() async {
    _currentAccountId = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_activeKey);
    _accounts = null;
  }

  /// 删除账号及其所有账本
  Future<void> deleteAccount(int accountId) async {
    await _load();
    _accounts!.removeWhere((a) => a.id == accountId);
    await BookService.instance.deleteAllBooksForAccount(accountId);
    if (_currentAccountId == accountId) {
      _currentAccountId = _accounts!.isNotEmpty ? _accounts!.first.id : null;
    }
    await _save();
  }

  /// 修改用户名
  Future<void> changeUsername(int accountId, String newUsername) async {
    await _load();
    if (newUsername.trim().isEmpty) throw Exception('用户名不能为空');
    if (_accounts!.any((a) => a.id != accountId && a.username == newUsername.trim())) {
      throw Exception('用户名已存在');
    }
    final idx = _accounts!.indexWhere((a) => a.id == accountId);
    if (idx == -1) throw Exception('账号不存在');
    final old = _accounts![idx];
    _accounts![idx] = Account(
      id: old.id,
      username: newUsername.trim(),
      createdAt: old.createdAt,
    );
    await _save();
  }
}
