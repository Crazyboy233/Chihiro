import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class DBHelper {
  static final DBHelper instance = DBHelper._init();
  static Database? _activeDatabase;
  static int? _activeBookId;
  static Database? _activeAccountDb;
  static int? _activeAccountId;
  static bool _isFfiInitialized = false;

  /// 账本级数据库版本号（v4：一次性分类修复迁移 + 索引）
  static const int bookDbVersion = 4;

  /// 账号级数据库版本号（v4：日程/打卡索引；v5：清理遗留 schedule_categories）
  static const int accountDbVersion = 5;

  DBHelper._init();

  // 支出分类（按 sort_order 升序排列）
  static const List<Map<String, Object>> _defaultExpenseCategories = [
    {'name': '餐饮', 'type': 'expense', 'icon': '🍜', 'color': '#EF4444', 'is_default': 1, 'sort_order': 1},
    {'name': '交通', 'type': 'expense', 'icon': '🚌', 'color': '#F59E0B', 'is_default': 1, 'sort_order': 2},
    {'name': '购物', 'type': 'expense', 'icon': '🛍️', 'color': '#8B5CF6', 'is_default': 1, 'sort_order': 3},
    {'name': '地铁', 'type': 'expense', 'icon': '🚇', 'color': '#3B82F6', 'is_default': 1, 'sort_order': 4},
    {'name': '蔬菜', 'type': 'expense', 'icon': '🥬', 'color': '#10B981', 'is_default': 1, 'sort_order': 5},
    {'name': '水果', 'type': 'expense', 'icon': '🍎', 'color': '#F97316', 'is_default': 1, 'sort_order': 6},
    {'name': '零食', 'type': 'expense', 'icon': '🍿', 'color': '#DC2626', 'is_default': 1, 'sort_order': 7},
    {'name': '运动', 'type': 'expense', 'icon': '🏃', 'color': '#059669', 'is_default': 1, 'sort_order': 8},
    {'name': '娱乐', 'type': 'expense', 'icon': '🎬', 'color': '#7C3AED', 'is_default': 1, 'sort_order': 9},
    {'name': '通讯', 'type': 'expense', 'icon': '📱', 'color': '#0284C7', 'is_default': 1, 'sort_order': 10},
    {'name': '住房', 'type': 'expense', 'icon': '🏠', 'color': '#D97706', 'is_default': 1, 'sort_order': 11},
    {'name': '游戏', 'type': 'expense', 'icon': '🎮', 'color': '#DB2777', 'is_default': 1, 'sort_order': 12},
    {'name': '长辈', 'type': 'expense', 'icon': '👪', 'color': '#64748B', 'is_default': 1, 'sort_order': 13},
    {'name': '社交', 'type': 'expense', 'icon': '👥', 'color': '#475569', 'is_default': 1, 'sort_order': 14},
    {'name': '日用', 'type': 'expense', 'icon': '🧻', 'color': '#0891B2', 'is_default': 1, 'sort_order': 15},
    {'name': '旅行', 'type': 'expense', 'icon': '✈️', 'color': '#6366F1', 'is_default': 1, 'sort_order': 16},
    {'name': '数码', 'type': 'expense', 'icon': '💻', 'color': '#14B8A6', 'is_default': 1, 'sort_order': 17},
    {'name': '学习', 'type': 'expense', 'icon': '📚', 'color': '#EAB308', 'is_default': 1, 'sort_order': 18},
    {'name': 'AI', 'type': 'expense', 'icon': '🤖', 'color': '#EC4899', 'is_default': 1, 'sort_order': 19},
    {'name': '孩子', 'type': 'expense', 'icon': '🧸', 'color': '#FFA726', 'is_default': 1, 'sort_order': 22},
    {'name': '研究', 'type': 'expense', 'icon': '🔬', 'color': '#795548', 'is_default': 1, 'sort_order': 23},
    {'name': '礼金', 'type': 'expense', 'icon': '🧧', 'color': '#F06292', 'is_default': 1, 'sort_order': 24},
    {'name': '办公', 'type': 'expense', 'icon': '🗂️', 'color': '#607D8B', 'is_default': 1, 'sort_order': 25},
    {'name': '维修', 'type': 'expense', 'icon': '🔧', 'color': '#5D4037', 'is_default': 1, 'sort_order': 26},
    {'name': '亲友', 'type': 'expense', 'icon': '🧑‍🤝‍🧑', 'color': '#388E3C', 'is_default': 1, 'sort_order': 27},
    {'name': '酒店', 'type': 'expense', 'icon': '🏨', 'color': '#8B4513', 'is_default': 1, 'sort_order': 28},
    {'name': '出去浪', 'type': 'expense', 'icon': '🌊', 'color': '#0288D1', 'is_default': 1, 'sort_order': 29},
    {'name': '买药', 'type': 'expense', 'icon': '💊', 'color': '#E53935', 'is_default': 1, 'sort_order': 30},
    {'name': '医院', 'type': 'expense', 'icon': '🏥', 'color': '#1E88E5', 'is_default': 1, 'sort_order': 31},
    {'name': '其他', 'type': 'expense', 'icon': '📦', 'color': '#64748B', 'is_default': 1, 'sort_order': 999},
  ];

  // 收入分类（按 sort_order 升序排列）
  static const List<Map<String, Object>> _defaultIncomeCategories = [
    {'name': '工资', 'type': 'income', 'icon': '💰', 'color': '#10B981', 'is_default': 1, 'sort_order': 1},
    {'name': '奖金', 'type': 'income', 'icon': '🎁', 'color': '#F59E0B', 'is_default': 1, 'sort_order': 2},
    {'name': '理财', 'type': 'income', 'icon': '📈', 'color': '#3B82F6', 'is_default': 1, 'sort_order': 3},
    {'name': '兼职', 'type': 'income', 'icon': '💼', 'color': '#8B5CF6', 'is_default': 1, 'sort_order': 4},
    {'name': '补助', 'type': 'income', 'icon': '🎗️', 'color': '#06B6D4', 'is_default': 1, 'sort_order': 5},
    {'name': '补偿', 'type': 'income', 'icon': '💵', 'color': '#84CC16', 'is_default': 1, 'sort_order': 6},
    {'name': '其他', 'type': 'income', 'icon': '📥', 'color': '#64748B', 'is_default': 1, 'sort_order': 999},
  ];

  static const List<Map<String, Object>> defaultCategories = [
    ..._defaultExpenseCategories,
    ..._defaultIncomeCategories,
  ];

  // ------- 数据库路径管理 -------

  /// 获取数据库文件所在目录
  static Future<String> getDbDir() async {
    final docDir = await getApplicationDocumentsDirectory();
    return docDir.path;
  }

  /// 获取指定账本的数据库文件完整路径
  static Future<String> getBookDbPath(int bookId) async {
    final dir = await getDbDir();
    return join(dir, 'chihiro_book_$bookId.db');
  }

  /// 旧版数据库路径（用于迁移）
  static Future<String> getLegacyDbPath() async {
    final dir = await getDbDir();
    return join(dir, 'qianxun.db');
  }

  /// 获取指定账号的数据库文件路径（日程、打卡）
  static Future<String> getAccountDbPath(int accountId) async {
    final dir = await getDbDir();
    return join(dir, 'chihiro_account_$accountId.db');
  }

  // ------- 迁移 -------

  /// 首次启动时检查是否需要将旧版 qianxun.db 迁移为新架构
  /// 返回 true 表示执行了迁移（DB 文件已重命名），调用方应初始化默认账号
  static Future<bool> migrateLegacyDbIfNeeded() async {
    final legacyPath = await getLegacyDbPath();
    final legacyFile = File(legacyPath);
    if (!await legacyFile.exists()) return false;

    final newPath = await getBookDbPath(1);
    final newFile = File(newPath);
    if (await newFile.exists()) {
      // 新旧文件同时存在，删除旧文件（已迁移过）
      try { await legacyFile.delete(); } catch (_) {}
      return false;
    }

    // 重命名旧数据库 → 新架构 book_1.db
    await legacyFile.rename(newPath);
    return true;
  }

  // ------- 活跃账本管理 -------

  int? get activeBookId => _activeBookId;

  /// 当前活跃账号 ID（日程/打卡所属账号）
  int? get activeAccountId => _activeAccountId;

  /// 设置当前活跃账本，如果与当前不同则关闭旧连接
  Future<void> setActiveBook(int bookId) async {
    if (_activeBookId == bookId && _activeDatabase != null) return;
    await _switchToBook(bookId);
  }

  Future<void> _switchToBook(int bookId) async {
    // 关闭旧连接
    if (_activeDatabase != null) {
      try { await _activeDatabase!.close(); } catch (_) {}
      _activeDatabase = null;
    }
    _activeBookId = bookId;

    // 初始化/打开新数据库
    final dbPath = await getBookDbPath(bookId);
    await _initFFI();

    _activeDatabase = await openDatabase(
      dbPath,
      version: bookDbVersion,
      onConfigure: _onConfigureDB,
      onCreate: _createDB,
      onUpgrade: _upgradeDB,
      onOpen: _onOpenDB,
    );
  }

  /// 关闭当前数据库连接
  Future<void> close() async {
    if (_activeDatabase != null) {
      await _activeDatabase!.close();
      _activeDatabase = null;
    }
    if (_activeAccountDb != null) {
      await _activeAccountDb!.close();
      _activeAccountDb = null;
    }
    _activeBookId = null;
    _activeAccountId = null;
  }

  // ------- 账号级数据库（日程、打卡） -------

  /// 账号 DB 访问（日程、打卡属于账号而非账本）
  Future<Database> get accountDatabase async {
    if (_activeAccountDb != null) return _activeAccountDb!;
    throw StateError('尚未设置活跃账号，请先调用 setActiveAccount()');
  }

  /// 设置活跃账号的数据库，首次打开时自动建表，
  /// 若旧账本 DB 中有遗留日程/打卡数据则迁移过来
  Future<void> setActiveAccount(int accountId) async {
    if (_activeAccountId == accountId && _activeAccountDb != null) return;
    if (_activeAccountDb != null) {
      try { await _activeAccountDb!.close(); } catch (_) {}
      _activeAccountDb = null;
    }
    _activeAccountId = accountId;

    final dbPath = await getAccountDbPath(accountId);
    final existed = File(dbPath).existsSync();
    await _initFFI();

    _activeAccountDb = await openDatabase(
      dbPath,
      version: accountDbVersion,
      onConfigure: _onConfigureDB,
      onCreate: _createAccountDB,
      onUpgrade: _upgradeAccountDB,
    );

    // 首次创建账号 DB 时，尝试从旧账本 DB 迁移日程、打卡数据
    if (!existed && _activeDatabase != null) {
      await _migrateScheduleHabitFromBook();
    }
  }

  Future<void> _migrateScheduleHabitFromBook() async {
    final bookDb = _activeDatabase;
    if (bookDb == null) return;
    final accDb = _activeAccountDb;
    if (accDb == null) return;

    try {
      // schedule_categories 已下线，不再迁移；schedules 去掉废弃的 category_id 列
      for (final table in ['schedules', 'habit_goals', 'habit_records']) {
        final rows = await bookDb.query(table);
        for (final row in rows) {
          final data = Map<String, dynamic>.from(row);
          if (table == 'schedules') data.remove('category_id');
          if (table == 'habit_records') {
            final goalRows = await accDb.query(
              'habit_goals',
              columns: ['id'],
              where: 'id = ?',
              whereArgs: [data['goal_id']],
              limit: 1,
            );
            if (goalRows.isEmpty) continue;
          }
          await accDb.insert(table, data,
              conflictAlgorithm: ConflictAlgorithm.ignore);
        }
      }
    } catch (_) {}
  }

  Future<void> _createAccountDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE schedules (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        description TEXT,
        start_time TEXT NOT NULL,
        end_time TEXT,
        reminder_time TEXT,
        is_all_day INTEGER DEFAULT 0,
        calendar_event_id TEXT,
        color TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE habit_goals (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        description TEXT,
        icon TEXT NOT NULL,
        color TEXT NOT NULL,
        frequency TEXT NOT NULL,
        target_days TEXT,
        custom_interval_days INTEGER,
        start_date TEXT NOT NULL,
        end_date TEXT,
        is_active INTEGER DEFAULT 1,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE habit_records (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        goal_id INTEGER NOT NULL,
        date TEXT NOT NULL,
        is_completed INTEGER DEFAULT 0,
        note TEXT,
        created_at TEXT NOT NULL,
        FOREIGN KEY (goal_id) REFERENCES habit_goals (id)
      )
    ''');

    await _createAccountIndexes(db);
  }

  Future<void> _createAccountIndexes(Database db) async {
    await db.execute(
        'CREATE INDEX IF NOT EXISTS idx_habit_records_goal_date ON habit_records(goal_id, date)');
    await db.execute(
        'CREATE INDEX IF NOT EXISTS idx_schedules_start_time ON schedules(start_time)');
    await db.execute(
        'CREATE INDEX IF NOT EXISTS idx_habit_goals_active_created ON habit_goals(is_active, created_at)');
  }

  Future<void> _upgradeAccountDB(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 3) {
      // 已移除功能遗留的旧表直接删除（数据不可恢复）
      await db.execute('DROP TABLE IF EXISTS countdown_days');
    }
    if (oldVersion < 4) {
      await _createAccountIndexes(db);
    }
    if (oldVersion < 5) {
      await _dropLegacyScheduleCategory(db);
    }
  }

  /// v5 一次性清理：下线遗留的 schedule_categories 表，
  /// 并重建 schedules 去除 category_id 列及其外键（SQLite 无法直接删除列约束）。
  Future<void> _dropLegacyScheduleCategory(Database db) async {
    final tableRows = await db.rawQuery(
        "SELECT name FROM sqlite_master WHERE type = 'table' AND name = 'schedules'");
    if (tableRows.isNotEmpty) {
      final info = await db.rawQuery('PRAGMA table_info(schedules)');
      final existingCols =
          info.map((r) => r['name'] as String).toSet();

      await db.execute('''
        CREATE TABLE schedules_new (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          title TEXT NOT NULL,
          description TEXT,
          start_time TEXT NOT NULL,
          end_time TEXT,
          reminder_time TEXT,
          is_all_day INTEGER DEFAULT 0,
          calendar_event_id TEXT,
          color TEXT,
          created_at TEXT NOT NULL,
          updated_at TEXT NOT NULL
        )
      ''');

      const targetCols = [
        'id',
        'title',
        'description',
        'start_time',
        'end_time',
        'reminder_time',
        'is_all_day',
        'calendar_event_id',
        'color',
        'created_at',
        'updated_at',
      ];
      final copyCols = targetCols.where(existingCols.contains).toList();
      final colList = copyCols.join(', ');
      await db.execute(
          'INSERT INTO schedules_new ($colList) SELECT $colList FROM schedules');
      await db.execute('DROP TABLE schedules');
      await db.execute('ALTER TABLE schedules_new RENAME TO schedules');
      await _createAccountIndexes(db);
    }
    await db.execute('DROP TABLE IF EXISTS schedule_categories');
    // 清理历史孤儿打卡记录（旧版删除打卡目标时未删关联记录）
    await db.delete(
      'habit_records',
      where: 'goal_id NOT IN (SELECT id FROM habit_goals)',
    );
  }

  // ------- 数据库访问 -------

  Future<Database> get database async {
    if (_activeDatabase != null) return _activeDatabase!;
    throw StateError('尚未设置活跃账本，请先调用 setActiveBook()');
  }

  // ------- 初始化与建表 -------

  /// 每个数据库连接都需要单独开启外键约束（SQLite 的 PRAGMA 不跨连接保存）
  Future<void> _onConfigureDB(Database db) async {
    await db.execute('PRAGMA foreign_keys = ON');
  }

  static Future<void> _initFFI() async {
    if (_isFfiInitialized) return;
    if (defaultTargetPlatform == TargetPlatform.windows ||
        defaultTargetPlatform == TargetPlatform.linux ||
        defaultTargetPlatform == TargetPlatform.macOS) {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
    }
    _isFfiInitialized = true;
  }

  Future<void> _onOpenDB(Database db) async {
    // 确保 habit_goals 表有 custom_interval_days 列（兜底处理）
    try {
      final columns = await db.rawQuery("PRAGMA table_info(habit_goals)");
      final hasColumn = columns.any((c) => c['name'].toString() == 'custom_interval_days');
      if (!hasColumn) {
        await db.execute('ALTER TABLE habit_goals ADD COLUMN custom_interval_days INTEGER');
      }
    } catch (_) {}
    await ensureDefaultCategories(db);
  }

  Future<void> _upgradeDB(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      try {
        await db.execute('ALTER TABLE schedules ADD COLUMN color TEXT');
      } catch (e) {}
    }
    if (oldVersion < 3) {
      try {
        await db.execute('ALTER TABLE habit_goals ADD COLUMN custom_interval_days INTEGER');
      } catch (e) {}
    }
    if (oldVersion < 4) {
      await _repairCategoriesV4(db);
      await _createBookIndexes(db);
    }
  }

  Future<void> _createBookIndexes(Database db) async {
    await db.execute(
        'CREATE INDEX IF NOT EXISTS idx_transactions_date_created ON transactions(date, created_at)');
    await db.execute(
        'CREATE INDEX IF NOT EXISTS idx_transactions_category_date ON transactions(category_id, date)');
    await db.execute(
        'CREATE INDEX IF NOT EXISTS idx_transactions_type_date ON transactions(type, date)');
    await db.execute(
        'CREATE INDEX IF NOT EXISTS idx_categories_type_sort ON categories(type, sort_order)');
  }

  Future<void> _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE categories (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        type TEXT NOT NULL,
        icon TEXT NOT NULL,
        color TEXT NOT NULL,
        is_default INTEGER DEFAULT 0,
        sort_order INTEGER DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE transactions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        type TEXT NOT NULL,
        category_id INTEGER NOT NULL,
        amount REAL NOT NULL,
        date TEXT NOT NULL,
        category_note TEXT,
        note TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        FOREIGN KEY (category_id) REFERENCES categories (id)
      )
    ''');

    await insertDefaultCategories(db);
    await _createBookIndexes(db);
  }

  // ============ 默认分类初始化与同步 ============

  /// 确保逻辑：只补齐缺失的内置默认分类与「其他」，不删除、不重定向、
  /// 不覆盖已有分类字段（历史清理与去重已移至 v4 一次性迁移 [_repairCategoriesV4]）。
  Future<void> ensureDefaultCategories(Database db) async {
    await db.transaction((txn) async {
      await _ensureFallbackCategories(txn);

      final rows = await txn.query('categories', columns: ['name', 'type']);
      final existingKeys = <String>{
        for (final row in rows) '${row['name']}__${row['type']}',
      };

      for (final category in defaultCategories) {
        final key = '${category['name']}__${category['type']}';
        if (existingKeys.contains(key)) continue;
        await txn.insert('categories', Map<String, dynamic>.from(category));
        existingKeys.add(key);
      }
    });
  }

  /// 确保 expense / income 的「其他」分类存在，返回 type → id 映射
  Future<Map<String, int>> _ensureFallbackCategories(DatabaseExecutor db) async {
    final result = <String, int>{};
    for (final type in const ['expense', 'income']) {
      const name = '其他';
      final existing = await db.query(
        'categories',
        columns: ['id'],
        where: 'name = ? AND type = ?',
        whereArgs: [name, type],
        limit: 1,
      );
      if (existing.isNotEmpty) {
        result[type] = existing.first['id'] as int;
        continue;
      }
      final defaultList =
          type == 'expense' ? _defaultExpenseCategories : _defaultIncomeCategories;
      final fallback = defaultList.firstWhere((c) => c['name'] == name,
          orElse: () => defaultList.last);
      final id = await db.insert('categories', Map<String, dynamic>.from(fallback));
      result[type] = id;
    }
    return result;
  }

  /// v4 一次性分类修复（在 onUpgrade 的事务内执行，不要嵌套 transaction）：
  /// 1. 清理历史误写入 expense 的「补助 / 补偿」，关联流水重定向到「其他」
  /// 2. 同 name+type 去重，保留 id 最小者，关联流水重定向到保留项
  /// 3. 保留自定义分类（不再按内置白名单删除），并校正 is_default 标记
  /// 4. 补齐缺失的内置默认分类，同步一次内置分类的 icon / color（不改 sort_order）
  Future<void> _repairCategoriesV4(Database db) async {
    // 1) 确保「其他」存在，作为重定向兜底
    final fallbackByType = await _ensureFallbackCategories(db);

    // 2) 清理历史错误分类
    final wrongRows = await db.query(
      'categories',
      columns: ['id'],
      where: 'name IN (?, ?) AND type = ?',
      whereArgs: ['补助', '补偿', 'expense'],
    );
    final wrongIds = wrongRows.map((r) => r['id'] as int).toList();
    if (wrongIds.isNotEmpty) {
      final placeholders = List.filled(wrongIds.length, '?').join(',');
      final fallbackId = fallbackByType['expense'];
      if (fallbackId != null) {
        await db.update(
          'transactions',
          {'category_id': fallbackId},
          where: 'category_id IN ($placeholders)',
          whereArgs: wrongIds,
        );
      }
      await db.delete(
        'categories',
        where: 'id IN ($placeholders)',
        whereArgs: wrongIds,
      );
    }

    // 3) 同 name+type 去重，保留 id 最小者
    final duplicateGroups = await db.rawQuery('''
      SELECT name, type, MIN(id) AS keep_id, GROUP_CONCAT(id) AS ids
      FROM categories
      GROUP BY name, type
      HAVING COUNT(*) > 1
    ''');
    for (final row in duplicateGroups) {
      final keepId = row['keep_id'] as int;
      final ids = (row['ids'] as String)
          .split(',')
          .map((e) => int.parse(e))
          .where((id) => id != keepId)
          .toList();
      if (ids.isEmpty) continue;
      final placeholders = List.filled(ids.length, '?').join(',');
      await db.update(
        'transactions',
        {'category_id': keepId},
        where: 'category_id IN ($placeholders)',
        whereArgs: ids,
      );
      await db.delete(
        'categories',
        where: 'id IN ($placeholders)',
        whereArgs: ids,
      );
    }

    // 4) 校正 is_default：白名单内置为 1，其余自定义分类保留并标为 0
    final defaultKeys = <String>{
      for (final c in defaultCategories) '${c['name']}__${c['type']}',
    };
    final rows = await db.query(
      'categories',
      columns: ['id', 'name', 'type', 'is_default'],
    );
    final existingKeys = <String>{};
    for (final row in rows) {
      final key = '${row['name']}__${row['type']}';
      existingKeys.add(key);
      final expected = defaultKeys.contains(key) ? 1 : 0;
      if ((row['is_default'] as int? ?? 0) != expected) {
        await db.update(
          'categories',
          {'is_default': expected},
          where: 'id = ?',
          whereArgs: [row['id']],
        );
      }
    }

    // 5) 补齐缺失的内置分类，并同步一次 icon / color（不覆盖 sort_order）
    for (final category in defaultCategories) {
      final key = '${category['name']}__${category['type']}';
      if (!existingKeys.contains(key)) {
        await db.insert('categories', Map<String, dynamic>.from(category));
        existingKeys.add(key);
        continue;
      }
      await db.update(
        'categories',
        {
          'icon': category['icon'],
          'color': category['color'],
        },
        where: 'name = ? AND type = ?',
        whereArgs: [category['name'], category['type']],
      );
    }

    // 6) 清理历史孤儿流水：分类不存在的流水按收支类型归到「其他」
    for (final type in const ['expense', 'income']) {
      final fallbackId = fallbackByType[type];
      if (fallbackId == null) continue;
      await db.rawUpdate(
        'UPDATE transactions SET category_id = ? '
        'WHERE type = ? AND category_id NOT IN (SELECT id FROM categories)',
        [fallbackId, type],
      );
    }
    final expenseFallback = fallbackByType['expense'];
    if (expenseFallback != null) {
      await db.rawUpdate(
        'UPDATE transactions SET category_id = ? '
        'WHERE category_id NOT IN (SELECT id FROM categories)',
        [expenseFallback],
      );
    }
  }

  Future<void> insertDefaultCategories(Database db, {String? type}) async {
    final categories = type == null
        ? defaultCategories
        : defaultCategories.where((category) => category['type'] == type);

    for (final category in categories) {
      await db.insert('categories', category);
    }
  }
}
