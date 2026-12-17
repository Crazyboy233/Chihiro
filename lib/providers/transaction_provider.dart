import 'package:flutter/material.dart';
import '../models/transaction.dart';
import '../services/database_service.dart';
import '../utils/date_utils.dart' as qx;

class TransactionProvider extends ChangeNotifier {
  List<Transaction> _transactions = [];
  List<Transaction> _expenseTransactions = [];
  Map<String, double> _summary = {'income': 0, 'expense': 0, 'balance': 0};
  bool _isLoading = false;
  DateTime _currentDate = qx.DateUtils.getBeijingTime();
  String _dateRangeType = 'month';
  int? _selectedCategoryId;
  String? _searchNote;
  DateTimeRange? _customDateRange;

  List<Transaction> _homeTransactions = [];
  Map<String, double> _homeSummary = {'income': 0, 'expense': 0, 'balance': 0};
  int? _homeFilterCategoryId;
  DateTime _homeMonth = qx.DateUtils.getBeijingTime();

  int? get selectedCategoryId => _selectedCategoryId;
  int? get homeFilterCategoryId => _homeFilterCategoryId;
  List<Transaction> get homeTransactions => _homeTransactions;
  Map<String, double> get homeSummary => _homeSummary;
  DateTime get homeMonth => _homeMonth;

  List<Transaction> get transactions => _transactions;
  List<Transaction> get expenseTransactions => _expenseTransactions;
  Map<String, double> get summary => _summary;
  bool get isLoading => _isLoading;
  DateTime get currentDate => _currentDate;
  String get dateRangeType => _dateRangeType;
  DateTimeRange? get customDateRange => _customDateRange;

  DateTimeRange get currentDateRange {
    if (_dateRangeType == 'custom' && _customDateRange != null) {
      return _customDateRange!;
    }
    switch (_dateRangeType) {
      case 'week':
        return DateTimeRange(
          start: qx.DateUtils.getStartOfWeek(_currentDate),
          end: qx.DateUtils.getEndOfWeek(_currentDate),
        );
      case 'year':
        return DateTimeRange(
          start: qx.DateUtils.getStartOfYear(_currentDate),
          end: qx.DateUtils.getEndOfYear(_currentDate),
        );
      case 'month':
      default:
        return DateTimeRange(
          start: qx.DateUtils.getStartOfMonth(_currentDate),
          end: qx.DateUtils.getEndOfMonth(_currentDate),
        );
    }
  }

  Future<void> loadTransactions() async {
    _isLoading = true;
    notifyListeners();

    try {
      final range = currentDateRange;
      _transactions = await DatabaseService.instance.getTransactions(
        startDate: range.start,
        endDate: range.end,
        categoryId: _selectedCategoryId,
        searchNote: _searchNote,
      );
      _expenseTransactions = _transactions.where((t) => t.type == 'expense').toList();
      _summary = await DatabaseService.instance.getSummaryByDateRange(
        range.start,
        range.end,
        categoryId: _selectedCategoryId,
      );
    } catch (e) {
    }

    await _loadHomeInternal();
    _isLoading = false;
    notifyListeners();
  }

  /// 首页：固定本月结余 + 跨月全部流水（可被首页分类筛选过滤）
  Future<void> loadHome() async {
    try {
      await _loadHomeInternal();
    } catch (_) {}
    notifyListeners();
  }

  Future<void> _loadHomeInternal() async {
    try {
      final now = qx.DateUtils.getBeijingTime();
      _homeMonth = now;
      final monthStart = qx.DateUtils.getStartOfMonth(now);
      final monthEnd = qx.DateUtils.getEndOfMonth(now);
      _homeSummary = await DatabaseService.instance.getSummaryByDateRange(
        monthStart,
        monthEnd,
      );
      _homeTransactions = await DatabaseService.instance.getTransactions(
        categoryId: _homeFilterCategoryId,
      );
    } catch (_) {}
  }

  void setHomeFilter(int? categoryId) {
    _homeFilterCategoryId = categoryId;
    loadHome();
  }

  void clearHomeFilter() {
    _homeFilterCategoryId = null;
    loadHome();
  }

  Future<void> addTransaction(Transaction transaction) async {
    await DatabaseService.instance.insertTransaction(transaction);
    await loadTransactions();
  }

  Future<void> updateTransaction(Transaction transaction) async {
    await DatabaseService.instance.updateTransaction(transaction);
    await loadTransactions();
  }

  Future<void> deleteTransaction(int id) async {
    await DatabaseService.instance.deleteTransaction(id);
    await loadTransactions();
  }

  void setDate(DateTime date) {
    _currentDate = date;
    loadTransactions();
  }

  void setDateRangeType(String type, {bool resetToCurrent = true}) {
    _dateRangeType = type;
    if (resetToCurrent && (type == 'month' || type == 'week' || type == 'year')) {
      _currentDate = qx.DateUtils.getBeijingTime();
    }
    loadTransactions();
  }

  void setCustomDateRange(DateTime start, DateTime end) {
    _dateRangeType = 'custom';
    _customDateRange = DateTimeRange(start: start, end: end);
    loadTransactions();
  }

  /// 跳转到指定年月（不重置到当前时间），用于筛选对话框的快速跳转
  void jumpToYearMonth(int year, int month) {
    _dateRangeType = 'month';
    _currentDate = DateTime(year, month);
    _customDateRange = null;
    loadTransactions();
  }

  /// 跳转到指定年（不重置到当前时间），用于筛选对话框的快速跳转
  void jumpToYear(int year) {
    _dateRangeType = 'year';
    _currentDate = DateTime(year);
    _customDateRange = null;
    loadTransactions();
  }

  void resetToCurrentDate() {
    _currentDate = qx.DateUtils.getBeijingTime();
    loadTransactions();
  }

  void setFilter({int? categoryId, String? searchNote}) {
    _selectedCategoryId = categoryId;
    _searchNote = searchNote;
    loadTransactions();
  }

  void clearFilter() {
    _selectedCategoryId = null;
    _searchNote = null;
    loadTransactions();
  }

  void previousPeriod() {
    switch (_dateRangeType) {
      case 'week':
        _currentDate = _currentDate.subtract(const Duration(days: 7));
        break;
      case 'year':
        _currentDate = DateTime(_currentDate.year - 1, _currentDate.month);
        break;
      case 'month':
      default:
        _currentDate = DateTime(_currentDate.year, _currentDate.month - 1);
        break;
    }
    loadTransactions();
  }

  void nextPeriod() {
    switch (_dateRangeType) {
      case 'week':
        _currentDate = _currentDate.add(const Duration(days: 7));
        break;
      case 'year':
        _currentDate = DateTime(_currentDate.year + 1, _currentDate.month);
        break;
      case 'month':
      default:
        _currentDate = DateTime(_currentDate.year, _currentDate.month + 1);
        break;
    }
    loadTransactions();
  }
}
