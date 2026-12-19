import 'dart:convert';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';
import 'db_helper.dart';

/// 数据导出/导入工具
///
/// 支持三种导出模式：
/// - 账本级：导出当前活跃账本的全部数据 → JSON
/// - 账号级：导出当前账号下所有账本的全部数据 → 一个嵌套 JSON
/// - 导入时自动识别文件类型（旧版 / 账本 / 账号），追加合并
class DataBackup {
  static const _backupVersion = 3;
  static const _backupTypeBook = 'book';
  static const _backupTypeAccount = 'account';

  // 账本级表（仅账单）
  static const List<String> _bookTables = ['categories', 'transactions'];

  // 账号级表（日程、打卡）
  static const List<String> _accountTables = [
    'schedules', 'habit_goals', 'habit_records',
  ];

  // ============================================================
  // 数据库路径 — 导出 / 导入时可能读取任意账本的 .db
  // ============================================================

  /// 打开指定账本的数据库连接（临时，用完即关）
  static Future<Database> _openBookDb(int bookId) async {
    final dbPath = await DBHelper.getBookDbPath(bookId);
    final file = File(dbPath);
    if (!await file.exists()) {
      throw Exception('账本数据文件不存在: $dbPath');
    }

    return await openDatabase(
      dbPath,
      version: DBHelper.bookDbVersion,
      readOnly: true,
    );
  }

  /// 从 DB 连接读取指定表的数据
  static Future<Map<String, List<Map<String, dynamic>>>> _readTables(
      Database db, List<String> tables) async {
    final result = <String, List<Map<String, dynamic>>>{};
    for (final table in tables) {
      try {
        final rows = await db.query(table);
        result[table] = rows.map((row) => Map<String, dynamic>.from(row)).toList();
      } catch (_) {
        result[table] = [];
      }
    }
    return result;
  }

  // ============================================================
  // 账本级导出 / 导入
  // ============================================================

  /// 导出单个账本 → JSON
  /// [bookId] 账本 ID，[bookName] 用于文件名
  static Future<String> exportBook(int bookId, String bookName) async {
    final db = await _openBookDb(bookId);
    try {
      final tables = await _readTables(db, _bookTables);
      final backup = {
        'type': _backupTypeBook,
        'version': _backupVersion,
        'book_name': bookName,
        'exported_at': DateTime.now().toIso8601String(),
        'tables': tables,
      };

      final dir = await _getBackupDirectory();
      final timestamp =
          DateTime.now().toIso8601String().replaceAll(':', '-').split('.')[0];
      final safe = bookName.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_');
      final fileName = 'chihiro_book_${safe}_$timestamp.json';
      final file = File(p.join(dir.path, fileName));
      await file.writeAsString(
        const JsonEncoder.withIndent('  ').convert(backup),
        encoding: utf8,
      );
      return file.path;
    } finally {
      await db.close();
    }
  }

  // ============================================================
  // 账号级导出
  // ============================================================

  /// 导出某个账号下的所有账本 + 账号级数据 → 一个嵌套 JSON
  static Future<String> exportAccount({
    required String accountName,
    required int accountId,
    required List<Map<String, dynamic>> bookMetas,
  }) async {
    final booksData = <Map<String, dynamic>>[];
    for (final meta in bookMetas) {
      final bookId = meta['id'] as int;
      final bookName = meta['name'] as String;
      final db = await _openBookDb(bookId);
      try {
        final tables = await _readTables(db, _bookTables);
        booksData.add({
          'name': bookName,
          'tables': tables,
        });
      } finally {
        await db.close();
      }
    }

    // 导出账号级数据（日程、打卡）
    final accountDbPath = await DBHelper.getAccountDbPath(accountId);
    Map<String, List<Map<String, dynamic>>> accountTables = {};
    if (File(accountDbPath).existsSync()) {
      final accDb = await openDatabase(accountDbPath,
          version: DBHelper.accountDbVersion, readOnly: true);
      try {
        accountTables = await _readTables(accDb, _accountTables);
      } finally {
        await accDb.close();
      }
    }

    final backup = {
      'type': _backupTypeAccount,
      'version': _backupVersion,
      'account_name': accountName,
      'exported_at': DateTime.now().toIso8601String(),
      'books': booksData,
      'account_tables': accountTables,
    };

    final dir = await _getBackupDirectory();
    final timestamp =
        DateTime.now().toIso8601String().replaceAll(':', '-').split('.')[0];
    final safe = accountName.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_');
    final fileName = 'chihiro_account_${safe}_$timestamp.json';
    final file = File(p.join(dir.path, fileName));
    await file.writeAsString(
      const JsonEncoder.withIndent('  ').convert(backup),
      encoding: utf8,
    );
    return file.path;
  }

  // ============================================================
  // 导入（自动识别类型）
  // ============================================================

  /// 导入 JSON 备份文件到当前活跃账本（仅支持单账本 / 旧版备份）。
  /// 账号级备份请走 [importAccountBackup]。
  /// 返回结果描述文本
  static Future<String> importFromFile(String filePath) async {
    final file = File(filePath);
    if (!await file.exists()) throw Exception('文件不存在: $filePath');

    final content = await file.readAsString(encoding: utf8);
    final data = jsonDecode(content) as Map<String, dynamic>;
    final type = data['type'] as String?;

    if (type == _backupTypeAccount) {
      throw Exception('该文件是账号级备份，请使用账号备份导入流程（importAccountBackup）');
    }

    final db = await DBHelper.instance.database;

    // ===== 单账本 / 旧版导入 =====
    final tables = data['tables'] as Map<String, dynamic>?;
    if (tables == null) throw Exception('文件格式不正确，缺少 tables 字段');

    final result = await _importTables(db, tables);
    final skipped = result['skipped'] ?? 0;
    return '${result['inserted']} 条新增 / ${result['merged']} 条合并'
        '${skipped > 0 ? ' / $skipped 条跳过' : ''}';
  }

  /// 账号级导入 —— 将每个账本的数据导入到对应的新账本中
  static Future<String> importAccountBackup(
    String filePath, {
    required int currentAccountId,
    required Future<int> Function(String name) createBook,
    required int currentBookId,
  }) async {
    final file = File(filePath);
    if (!await file.exists()) throw Exception('文件不存在: $filePath');

    final content = await file.readAsString(encoding: utf8);
    final data = jsonDecode(content) as Map<String, dynamic>;
    final type = data['type'] as String?;

    if (type != _backupTypeAccount) {
      throw Exception('该文件不是账号备份，请用普通导入功能');
    }

    final books = data['books'] as List<dynamic>?;
    if (books == null || books.isEmpty) throw Exception('账号备份中没有账本数据');

    int totalInserted = 0;
    int totalMerged = 0;
    int totalSkipped = 0;
    final results = <String>[];

    try {
      for (final bookData in books) {
        final bookMap = bookData as Map<String, dynamic>;
        final bookName = bookMap['name'] as String? ?? '未命名账本';
        final tables = bookMap['tables'] as Map<String, dynamic>?;
        if (tables == null) continue;

        // 创建新账本
        int newBookId;
        try {
          newBookId = await createBook(bookName);
        } catch (e) {
          results.add('「$bookName」创建失败: $e');
          continue;
        }

        // 切换到该账本的 DB 导入数据
        await DBHelper.instance.setActiveBook(newBookId);
        final db = await DBHelper.instance.database;
        final result = await _importTables(db, tables);
        final ins = result['inserted'] as int;
        final mg = result['merged'] as int;
        final sk = result['skipped'] ?? 0;
        totalInserted += ins;
        totalMerged += mg;
        totalSkipped += sk;
        results.add('「$bookName」: $ins 新增 / $mg 合并${sk > 0 ? ' / $sk 跳过' : ''}');
      }

      // 导入账号级数据（日程、打卡）到账号 DB
      final accountTables = data['account_tables'] as Map<String, dynamic>?;
      if (accountTables != null && accountTables.isNotEmpty) {
        try {
          final accDb = await DBHelper.instance.accountDatabase;
          final result = await _importTables(accDb, accountTables);
          final ins = result['inserted'] as int;
          final mg = result['merged'] as int;
          final sk = result['skipped'] ?? 0;
          totalInserted += ins;
          totalMerged += mg;
          totalSkipped += sk;
          results.add('日程打卡: $ins 新增 / $mg 合并${sk > 0 ? ' / $sk 跳过' : ''}');
        } catch (e) {
          results.add('日程打卡导入失败: $e');
        }
      }

      return '${results.join('\n')}\n合计 $totalInserted 新增 / $totalMerged 合并'
          '${totalSkipped > 0 ? ' / $totalSkipped 跳过' : ''}';
    } finally {
      // 导入完成后切回原来的活跃账本（异常时同样恢复）
      await DBHelper.instance.setActiveBook(currentBookId);
    }
  }

  /// 获取备份文件的书名（用于 UI 提示），无法解析则返回 null
  static Future<String?> getBackupBookName(String filePath) async {
    try {
      final file = File(filePath);
      if (!await file.exists()) return null;
      final content = await file.readAsString(encoding: utf8);
      final data = jsonDecode(content) as Map<String, dynamic>;
      final type = data['type'] as String?;
      if (type == _backupTypeBook) return data['book_name'] as String?;
      if (type == _backupTypeAccount) return data['account_name'] as String?;
      return null;
    } catch (_) {
      return null;
    }
  }

  /// 获取备份文件类型（用于 UI 展示确认信息）
  static Future<String> detectBackupType(String filePath) async {
    try {
      final file = File(filePath);
      if (!await file.exists()) return 'unknown';
      final content = await file.readAsString(encoding: utf8);
      final data = jsonDecode(content) as Map<String, dynamic>;
      final type = data['type'] as String?;
      if (type == _backupTypeAccount) return 'account';
      if (type == _backupTypeBook) return 'book';
      return 'legacy';
    } catch (_) {
      return 'unknown';
    }
  }

  // ============================================================
  // 通用导入逻辑
  // ============================================================

  static Future<Map<String, int>> _importTables(Database db, Map<String, dynamic> tables) async {
    // 各主表的 旧id → 新id 映射
    final Map<String, Map<int, int>> idMappings = {};
    int inserted = 0;
    int merged = 0;
    int skipped = 0;

    // 默认分类映射
    final defaultByKey = <String, Map<String, Object>>{
      for (final c in DBHelper.defaultCategories) '${c['name']}__${c['type']}': c,
    };
    final allowedKeys = defaultByKey.keys.toSet();

    await db.transaction((txn) async {
      // ===== 特殊处理：categories 表 =====
      final categoryRows = tables['categories'] as List<dynamic>?;
      if (categoryRows != null && categoryRows.isNotEmpty) {
        final allRows = await txn.query('categories');
        final existingByKey = <String, int>{};
        for (final e in allRows) {
          existingByKey['${e['name']}__${e['type']}'] = e['id'] as int;
        }

        final categoryMapping = <int, int>{};
        for (final row in categoryRows) {
          final map = Map<String, dynamic>.from(row as Map);
          final oldId = map['id'] as int?;
          if (oldId == null) continue;

          final name = (map['name'] as String?)?.trim() ?? '';
          final type = (map['type'] as String?)?.trim() ?? '';
          if (name.isEmpty) continue;
          final key = '${name}__$type';

          if (existingByKey.containsKey(key)) {
            categoryMapping[oldId] = existingByKey[key]!;
            merged++;
            continue;
          }

          if (allowedKeys.contains(key)) {
            final d = defaultByKey[key]!;
            final newId = await txn.insert('categories', Map<String, dynamic>.from(d));
            categoryMapping[oldId] = newId;
            existingByKey[key] = newId;
            inserted++;
            continue;
          }

          // 自定义分类：保留为独立分类（is_default 固定为 0），不重定向到「其他」
          final custom = Map<String, dynamic>.from(map);
          custom.remove('id');
          custom['name'] = name;
          custom['type'] = type;
          final icon = (custom['icon'] as String?)?.trim() ?? '';
          custom['icon'] = icon.isEmpty ? '📦' : icon;
          final color = (custom['color'] as String?)?.trim() ?? '';
          custom['color'] = color.isEmpty ? '#64748B' : color;
          custom['is_default'] = 0;
          custom['sort_order'] = custom['sort_order'] ?? 0;
          final newId = await txn.insert('categories', custom);
          categoryMapping[oldId] = newId;
          existingByKey[key] = newId;
          inserted++;
        }
        idMappings['categories'] = categoryMapping;
      }

      // 本地「其他」分类兜底 id（仅账本库有 categories 表；明细外键映射缺失时使用）
      final localFallback = <String, int>{};
      final hasCategories = (await txn.rawQuery(
              "SELECT name FROM sqlite_master WHERE type = 'table' AND name = 'categories'"))
          .isNotEmpty;
      if (hasCategories) {
        for (final type in const ['expense', 'income']) {
          final rows = await txn.query(
            'categories',
            columns: ['id'],
            where: 'name = ? AND type = ?',
            whereArgs: ['其他', type],
            limit: 1,
          );
          if (rows.isNotEmpty) {
            localFallback[type] = rows.first['id'] as int;
          }
        }
      }

      // ===== 其余主表（habit_goals；旧备份中的 schedule_categories 已下线，直接忽略） =====
      for (final table in ['habit_goals']) {
        final rows = tables[table] as List<dynamic>?;
        if (rows == null || rows.isEmpty) continue;

        final existingRows = <Map<String, dynamic>>[
          for (final row in await txn.query(table))
            Map<String, dynamic>.from(row),
        ];
        final mapping = <int, int>{};

        for (final row in rows) {
          final map = Map<String, dynamic>.from(row as Map);
          final oldId = map['id'] as int?;
          if (oldId == null) continue;

          final existingId = _findExistingIdInMemory(table, map, existingRows);
          if (existingId != null) {
            mapping[oldId] = existingId;
            merged++;
          } else {
            final copy = Map<String, dynamic>.from(map);
            copy.remove('id');
            final newId = await txn.insert(table, copy);
            mapping[oldId] = newId;
            final stored = Map<String, dynamic>.from(copy);
            stored['id'] = newId;
            existingRows.add(stored);
            inserted++;
          }
        }
        idMappings[table] = mapping;
      }

      // ===== 明细表（transactions, schedules, habit_records） =====
      // 备份中已移除的表不在此列表内，导入时自动忽略
      for (final table in ['transactions', 'schedules', 'habit_records']) {
        final rows = tables[table] as List<dynamic>?;
        if (rows == null || rows.isEmpty) continue;

        final masterTable = _getMasterTableForDetail(table);
        final mapping = idMappings[masterTable] ?? {};
        final fkColumn = _getFkColumnForDetail(table);

        final existingRows = await txn.query(table);
        final existingKeys = <String>{
          for (final existing in existingRows)
            _detailRowKey(table, Map<String, dynamic>.from(existing)),
        };

        for (final row in rows) {
          final map = Map<String, dynamic>.from(row as Map);
          map.remove('id');

          if (table == 'schedules') {
            // 旧备份可能带已下线的 category_id，导入时丢弃
            map.remove('category_id');
          } else if (table == 'transactions') {
            // 分类映射缺失（备份缺 categories 或引用损坏）时归到本地同类型「其他」
            final oldFk = map['category_id'];
            int? newFk = oldFk is int ? mapping[oldFk] : null;
            newFk ??= localFallback[
                    map['type'] == 'income' ? 'income' : 'expense'] ??
                localFallback['expense'];
            if (newFk == null) {
              skipped++;
              continue;
            }
            map['category_id'] = newFk;
          } else if (table == 'habit_records') {
            // 打卡目标映射缺失（目标被跳过或引用损坏）时丢弃该记录
            final oldFk = map['goal_id'];
            final newFk = oldFk is int ? mapping[oldFk] : null;
            if (newFk == null) {
              skipped++;
              continue;
            }
            map['goal_id'] = newFk;
          } else if (fkColumn != null && map[fkColumn] != null) {
            final oldFk = map[fkColumn] as int;
            if (mapping[oldFk] != null) {
              map[fkColumn] = mapping[oldFk]!;
            }
          }

          final key = _detailRowKey(table, map);
          if (existingKeys.contains(key)) {
            merged++;
            continue;
          }
          await txn.insert(table, map);
          existingKeys.add(key);
          inserted++;
        }
      }
    });

    return {'inserted': inserted, 'merged': merged, 'skipped': skipped};
  }

  /// 明细表自然键（便于导入去重；需在所在表的 FK 映射为本地 id 后调用）
  static String _detailRowKey(String table, Map<String, dynamic> row) {
    switch (table) {
      case 'transactions':
        final amount = row['amount'];
        final amountKey = amount is num
            ? (amount * 100).round()
            : amount;
        return jsonEncode([
          row['type'],
          row['category_id'],
          amountKey,
          row['date'],
          row['category_note'],
          row['note'],
          row['created_at'],
        ]);
      case 'schedules':
        return jsonEncode([
          row['title'],
          row['start_time'],
          row['end_time'],
          row['is_all_day'] ?? 0,
          row['created_at'],
        ]);
      case 'habit_records':
        return jsonEncode([row['goal_id'], row['date']]);
      default:
        return jsonEncode(row.values.toList());
    }
  }

  static int? _findExistingIdInMemory(
      String table, Map<String, dynamic> a, List<Map<String, dynamic>> existingRows) {
    for (final existing in existingRows) {
      bool match = false;
      switch (table) {
        case 'categories':
          match = a['name'] == existing['name'] && a['type'] == existing['type'];
          break;
        case 'habit_goals':
          match = a['name'] == existing['name'] && a['start_date'] == existing['start_date'];
          break;
      }
      if (match) return existing['id'] as int;
    }
    return null;
  }

  static String _getMasterTableForDetail(String table) {
    switch (table) {
      case 'transactions':
        return 'categories';
      case 'habit_records':
        return 'habit_goals';
      default:
        return table;
    }
  }

  static String? _getFkColumnForDetail(String table) {
    switch (table) {
      case 'transactions':
        return 'category_id';
      case 'habit_records':
        return 'goal_id';
      default:
        return null;
    }
  }

  // ============================================================
  // 文件目录与扫描
  // ============================================================

  static const String _androidStoragePrefix = '/storage/emulated/0';
  static const String _publicSubDir = 'Download/ChihiroBackup';

  static Future<Directory> _getBackupDirectory() async {
    try {
      final publicPath = p.join(_androidStoragePrefix, _publicSubDir);
      final publicDir = Directory(publicPath);
      if (!await publicDir.exists()) {
        await publicDir.create(recursive: true);
      }
      final testFile = File(p.join(publicDir.path, '.chihiro_write_test'));
      await testFile.writeAsString('ok');
      await testFile.delete();
      return publicDir;
    } catch (_) {}

    try {
      final externalDirs = await getExternalStorageDirectories();
      if (externalDirs != null && externalDirs.isNotEmpty) {
        final dir = Directory(p.join(externalDirs.first.path, 'Backup'));
        if (!await dir.exists()) await dir.create(recursive: true);
        return dir;
      }
    } catch (_) {}

    final docDir = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(docDir.path, 'Backup'));
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  static Future<String> getBackupDirectoryPath() async {
    final dir = await _getBackupDirectory();
    return dir.path;
  }

  static Future<List<File>> listBackupFiles() async {
    final dir = await _getBackupDirectory();
    if (!await dir.exists()) return [];

    final entities = dir.listSync(recursive: false).whereType<File>().toList();
    entities.sort((a, b) => b.path.compareTo(a.path));
    return entities;
  }

  static Future<void> deleteBackupFile(String path) async {
    final file = File(path);
    if (await file.exists()) {
      await file.delete();
    }
  }

  static Future<String?> pickBackupFile() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['json', 'JSON', 'Json'],
        dialogTitle: '选择备份文件',
      );
      if (result == null || result.files.isEmpty) return null;
      final path = result.files.single.path;
      if (path == null) throw Exception('所选文件无法被应用访问');
      return path;
    } catch (e) {
      throw Exception('选择文件失败: $e');
    }
  }
}
