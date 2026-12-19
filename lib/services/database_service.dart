import '../models/category.dart';
import '../models/transaction.dart';
import '../models/schedule.dart';
import '../models/habit_goal.dart';
import '../models/habit_record.dart';
import '../utils/db_helper.dart';

class DatabaseService {
  static final DatabaseService instance = DatabaseService._init();
  DatabaseService._init();

  Future<int> insertTransaction(Transaction transaction) async {
    final db = await DBHelper.instance.database;
    return await db.insert('transactions', transaction.toMap());
  }

  Future<int> updateTransaction(Transaction transaction) async {
    final db = await DBHelper.instance.database;
    return await db.update(
      'transactions',
      transaction.toMap(),
      where: 'id = ?',
      whereArgs: [transaction.id],
    );
  }

  Future<int> deleteTransaction(int id) async {
    final db = await DBHelper.instance.database;
    return await db.delete(
      'transactions',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<List<Transaction>> getTransactions({
    DateTime? startDate,
    DateTime? endDate,
    int? categoryId,
    String? searchNote,
    int? limit,
    int? offset,
  }) async {
    final db = await DBHelper.instance.database;
    String query = 'SELECT * FROM transactions';
    List<String> conditions = [];
    List<dynamic> args = [];

    if (startDate != null && endDate != null) {
      conditions.add('date BETWEEN ? AND ?');
      args.add(startDate.toIso8601String().split('T')[0]);
      args.add(endDate.toIso8601String().split('T')[0]);
    }

    if (categoryId != null) {
      conditions.add('category_id = ?');
      args.add(categoryId);
    }

    if (searchNote != null && searchNote.isNotEmpty) {
      conditions.add('(category_note LIKE ? OR note LIKE ?)');
      args.add('%$searchNote%');
      args.add('%$searchNote%');
    }

    if (conditions.isNotEmpty) {
      query += ' WHERE ${conditions.join(' AND ')}';
    }

    query += ' ORDER BY date DESC, created_at DESC';
    if (limit != null) {
      query += ' LIMIT ?';
      args.add(limit);
      if (offset != null) {
        query += ' OFFSET ?';
        args.add(offset);
      }
    }

    final List<Map<String, dynamic>> maps = await db.rawQuery(query, args);

    return List.generate(maps.length, (i) => Transaction.fromMap(maps[i]));
  }

  /// 搜索记账记录（关键字搜索：分类名称、分类备注、备注）
  /// 不受日期范围限制，搜索当前账本所有记录
  Future<List<Transaction>> searchTransactions(String keyword) async {
    final db = await DBHelper.instance.database;
    final pattern = '%$keyword%';

    final List<Map<String, dynamic>> maps = await db.rawQuery('''
      SELECT t.* FROM transactions t
      LEFT JOIN categories c ON t.category_id = c.id
      WHERE c.name LIKE ? OR t.category_note LIKE ? OR t.note LIKE ? OR CAST(t.amount AS TEXT) LIKE ?
      ORDER BY t.date DESC, t.created_at DESC
    ''', [pattern, pattern, pattern, pattern]);

    return List.generate(maps.length, (i) => Transaction.fromMap(maps[i]));
  }

  Future<Map<String, double>> getSummaryByDateRange(
    DateTime startDate,
    DateTime endDate, {
    int? categoryId,
  }) async {
    final db = await DBHelper.instance.database;
    final startStr = startDate.toIso8601String().split('T')[0];
    final endStr = endDate.toIso8601String().split('T')[0];
    final catCond = categoryId != null ? ' AND category_id = ?' : '';
    final incomeArgs = ['income', startStr, endStr, if (categoryId != null) categoryId];
    final expenseArgs = ['expense', startStr, endStr, if (categoryId != null) categoryId];

    final incomeResult = await db.rawQuery('''
      SELECT COALESCE(SUM(amount), 0) as total 
      FROM transactions 
      WHERE type = ? AND date BETWEEN ? AND ?$catCond
    ''', incomeArgs);

    final expenseResult = await db.rawQuery('''
      SELECT COALESCE(SUM(amount), 0) as total 
      FROM transactions 
      WHERE type = ? AND date BETWEEN ? AND ?$catCond
    ''', expenseArgs);

    final income = (incomeResult.first['total'] as num?)?.toDouble() ?? 0.0;
    final expense = (expenseResult.first['total'] as num?)?.toDouble() ?? 0.0;

    return {
      'income': income,
      'expense': expense,
      'balance': income - expense,
    };
  }

  Future<Map<String, double>> getCategorySummary(DateTime startDate, DateTime endDate, String type) async {
    final db = await DBHelper.instance.database;
    final startStr = startDate.toIso8601String().split('T')[0];
    final endStr = endDate.toIso8601String().split('T')[0];

    final result = await db.rawQuery('''
      SELECT c.name, SUM(t.amount) as total
      FROM transactions t
      JOIN categories c ON t.category_id = c.id
      WHERE t.type = ? AND t.date BETWEEN ? AND ?
      GROUP BY c.id
      ORDER BY total DESC
    ''', [type, startStr, endStr]);

    Map<String, double> summary = {};
    for (var row in result) {
      summary[row['name'] as String] = (row['total'] as num).toDouble();
    }

    return summary;
  }

  Future<int> insertCategory(Category category) async {
    final db = await DBHelper.instance.database;
    final name = category.name.trim();
    if (name.isEmpty) {
      throw StateError('分类名称不能为空');
    }
    final duplicate = await db.query(
      'categories',
      columns: ['id'],
      where: 'name = ? AND type = ?',
      whereArgs: [name, category.type],
      limit: 1,
    );
    if (duplicate.isNotEmpty) {
      throw StateError('分类「$name」已存在');
    }
    final data = category.toMap();
    data.remove('id');
    data['name'] = name;
    data['is_default'] = 0;
    return await db.insert('categories', data);
  }

  Future<int> updateCategory(Category category) async {
    final db = await DBHelper.instance.database;
    final id = category.id;
    if (id == null) return 0;
    final existing = await db.query(
      'categories',
      columns: ['name', 'type', 'is_default'],
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (existing.isEmpty) return 0;
    final name = category.name.trim();
    if (name.isEmpty) {
      throw StateError('分类名称不能为空');
    }
    final existingRow = existing.first;
    final isDefault = (existingRow['is_default'] as int? ?? 0) == 1;
    if (isDefault &&
        (name != existingRow['name'] || category.type != existingRow['type'])) {
      throw StateError('内置分类不可修改名称或类型');
    }
    final duplicate = await db.query(
      'categories',
      columns: ['id'],
      where: 'name = ? AND type = ? AND id != ?',
      whereArgs: [name, category.type, id],
      limit: 1,
    );
    if (duplicate.isNotEmpty) {
      throw StateError('分类「$name」已存在');
    }
    final data = category.toMap();
    data['name'] = name;
    data['is_default'] = isDefault ? 1 : 0;
    return await db.update(
      'categories',
      data,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> deleteCategory(int id) async {
    final db = await DBHelper.instance.database;
    return await db.transaction((txn) async {
      final rows = await txn.query(
        'categories',
        columns: ['id', 'name', 'type', 'is_default'],
        where: 'id = ?',
        whereArgs: [id],
        limit: 1,
      );
      if (rows.isEmpty) return 0;
      final row = rows.first;
      final isDefault = (row['is_default'] as int? ?? 0) == 1;
      if (isDefault || row['name'] == '其他') {
        throw StateError('内置分类不可删除');
      }
      final type = row['type'] as String;
      final fallbackRows = await txn.query(
        'categories',
        columns: ['id'],
        where: 'name = ? AND type = ?',
        whereArgs: ['其他', type],
        limit: 1,
      );
      if (fallbackRows.isEmpty) {
        throw StateError('缺少默认「其他」分类，无法删除');
      }
      final fallbackId = fallbackRows.first['id'] as int;
      if (fallbackId != id) {
        await txn.update(
          'transactions',
          {'category_id': fallbackId},
          where: 'category_id = ?',
          whereArgs: [id],
        );
      }
      return await txn.delete('categories', where: 'id = ?', whereArgs: [id]);
    });
  }

  Future<List<Category>> getCategories(String type) async {
    final db = await DBHelper.instance.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'categories',
      where: 'type = ?',
      whereArgs: [type],
      orderBy: 'sort_order ASC, name ASC',
    );
    return List.generate(maps.length, (i) => Category.fromMap(maps[i]));
  }

  Future<List<Category>> getAllCategories() async {
    final db = await DBHelper.instance.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'categories',
      orderBy: 'type ASC, sort_order ASC',
    );
    return List.generate(maps.length, (i) => Category.fromMap(maps[i]));
  }

  /// ⚠️ 已废弃：默认分类的初始化统一由 DBHelper 负责
  /// （在数据库打开时自动调用 ensureDefaultCategories）
  /// 保留此方法仅为了兼容历史代码，内部直接转发到 DBHelper
  Future<void> initializeDefaultCategories() async {
    final db = await DBHelper.instance.database;
    await DBHelper.instance.ensureDefaultCategories(db);
  }

  Future<int> insertSchedule(Schedule schedule) async {
    final db = await DBHelper.instance.accountDatabase;
    return await db.insert('schedules', schedule.toMap());
  }

  Future<int> updateSchedule(Schedule schedule) async {
    final db = await DBHelper.instance.accountDatabase;
    return await db.update(
      'schedules',
      schedule.toMap(),
      where: 'id = ?',
      whereArgs: [schedule.id],
    );
  }

  Future<int> deleteSchedule(int id) async {
    final db = await DBHelper.instance.accountDatabase;
    return await db.delete(
      'schedules',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<List<Schedule>> getSchedulesByDateRange(DateTime startDate, DateTime endDate) async {
    final db = await DBHelper.instance.accountDatabase;
    final endOfRange = DateTime(endDate.year, endDate.month, endDate.day, 23, 59, 59);
    final List<Map<String, dynamic>> maps = await db.query(
      'schedules',
      where: 'start_time <= ? AND (end_time IS NULL OR end_time >= ?)',
      whereArgs: [
        endOfRange.toIso8601String(),
        startDate.toIso8601String(),
      ],
      orderBy: 'start_time ASC',
    );
    return List.generate(maps.length, (i) => Schedule.fromMap(maps[i]));
  }

  Future<int> insertHabitGoal(HabitGoal goal) async {
    final db = await DBHelper.instance.accountDatabase;
    return await db.insert('habit_goals', goal.toMap());
  }

  Future<int> updateHabitGoal(HabitGoal goal) async {
    final db = await DBHelper.instance.accountDatabase;
    return await db.update(
      'habit_goals',
      goal.toMap(),
      where: 'id = ?',
      whereArgs: [goal.id],
    );
  }

  Future<int> deleteHabitGoal(int id) async {
    final db = await DBHelper.instance.accountDatabase;
    return await db.transaction((txn) async {
      await txn.delete(
        'habit_records',
        where: 'goal_id = ?',
        whereArgs: [id],
      );
      return await txn.delete(
        'habit_goals',
        where: 'id = ?',
        whereArgs: [id],
      );
    });
  }

  Future<List<HabitGoal>> getActiveHabitGoals() async {
    final db = await DBHelper.instance.accountDatabase;
    final List<Map<String, dynamic>> maps = await db.query(
      'habit_goals',
      where: 'is_active = ?',
      whereArgs: [1],
      orderBy: 'created_at DESC',
    );
    return List.generate(maps.length, (i) => HabitGoal.fromMap(maps[i]));
  }

  Future<int> insertHabitRecord(HabitRecord record) async {
    final db = await DBHelper.instance.accountDatabase;
    return await db.insert('habit_records', record.toMap());
  }

  Future<List<HabitRecord>> getHabitRecords(int goalId, DateTime startDate, DateTime endDate) async {
    final db = await DBHelper.instance.accountDatabase;
    final List<Map<String, dynamic>> maps = await db.query(
      'habit_records',
      where: 'goal_id = ? AND date BETWEEN ? AND ?',
      whereArgs: [
        goalId,
        startDate.toIso8601String().split('T')[0],
        endDate.toIso8601String().split('T')[0],
      ],
      orderBy: 'date ASC',
    );
    return List.generate(maps.length, (i) => HabitRecord.fromMap(maps[i]));
  }

  Future<int> updateHabitRecord(HabitRecord record) async {
    final db = await DBHelper.instance.accountDatabase;
    return await db.update(
      'habit_records',
      record.toMap(),
      where: 'id = ?',
      whereArgs: [record.id],
    );
  }
}
