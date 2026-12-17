import 'package:flutter/material.dart';

/// 图标名称映射：分类 / 打卡目标 / 导航均使用 SVG 符号 id（见 svg_icons.dart）。
class AppIcons {
  static const IconData home = Icons.home_outlined;
  static const IconData homeFilled = Icons.home;
  static const IconData statistics = Icons.bar_chart_outlined;
  static const IconData statisticsFilled = Icons.bar_chart;
  static const IconData schedule = Icons.calendar_today_outlined;
  static const IconData scheduleFilled = Icons.calendar_today;
  static const IconData settings = Icons.settings_outlined;
  static const IconData settingsFilled = Icons.settings;

  static const IconData add = Icons.add;
  static const IconData edit = Icons.edit_outlined;
  static const IconData delete = Icons.delete_outline;
  static const IconData search = Icons.search;
  static const IconData filter = Icons.filter_list_outlined;
  static const IconData calendar = Icons.calendar_today_outlined;
  static const IconData arrowBack = Icons.arrow_back;
  static const IconData check = Icons.check;
  static const IconData close = Icons.close;
  static const IconData more = Icons.more_vert;
  static const IconData chevronLeft = Icons.chevron_left;
  static const IconData chevronRight = Icons.chevron_right;

  /// 底部 dock / 顶栏 / 通用线性图标（SVG 符号 id）
  static const String navHome = 'i-home';
  static const String navChart = 'i-chart';
  static const String navCal = 'i-cal';
  static const String navCheck = 'i-check';
  static const String navUser = 'i-user';
  static const String pie = 'i-pie';
  static const String searchIcon = 'i-search';
  static const String filterIcon = 'i-filter';
  static const String plus = 'i-plus';
  static const String chevRight = 'i-chev-r';
  static const String chevLeft = 'i-chev-l';
  static const String chevDown = 'i-chev-d';
  static const String moon = 'i-moon';
  static const String pen = 'i-pen';
  static const String userPlus = 'i-user-plus';
  static const String book = 'i-book';
  static const String db = 'i-db';
  static const String doc = 'i-doc';
  static const String x = 'i-x';
  static const String text = 'i-text';
  static const String clock = 'i-clock';
  static const String checkPlain = 'i-check-plain';
  static const String drag = 'i-drag';

  /// 交易分类 20 个 Lucide 映射 + 其余内置分类兜底
  static const Map<String, String> categoryIcons = {
    '餐饮': 'l-utensils',
    '交通': 'l-bus-front',
    '购物': 'l-shopping-bag',
    '地铁': 'l-tram-front',
    '蔬菜': 'l-leaf',
    '水果': 'l-apple',
    '零食': 'l-popcorn',
    '运动': 'l-dumbbell',
    '娱乐': 'l-clapperboard',
    '通讯': 'l-message-circle',
    '住房': 'l-house',
    '游戏': 'l-gamepad-2',
    '长辈': 'l-user-round',
    '社交': 'l-users',
    '日用': 'l-package',
    '旅行': 'l-plane',
    '数码': 'l-laptop',
    '学习': 'l-book-open',
    'AI': 'l-bot',
    '孩子': 'l-baby',
    '工资': 'l-receipt-text',
    '奖金': 'l-trophy',
    '理财': 'l-waves',
    '兼职': 'l-notebook-pen',
    '补助': 'l-package',
    '补偿': 'l-book',
    '研究': 'l-brain',
    '礼金': 'l-receipt-text',
    '办公': 'l-laptop',
    '维修': 'l-hand-fist',
    '亲友': 'l-users',
    '酒店': 'l-house',
    '出去浪': 'l-waves',
    '买药': 'l-droplet',
    '医院': 'l-target',
    '其他': 'l-receipt-text',
  };

  static String categoryIconName(String categoryName) =>
      categoryIcons[categoryName] ?? 'l-receipt-text';

  /// 打卡目标 20 个 Lucide 候选（顺序与设计稿一致）
  static const List<String> habitIcons = [
    'l-footprints',
    'l-book-open',
    'l-droplet',
    'l-flower-2',
    'l-music',
    'l-palette',
    'l-hand-fist',
    'l-notebook-pen',
    'l-brain',
    'l-target',
    'l-book',
    'l-gamepad-2',
    'l-clapperboard',
    'l-dumbbell',
    'l-waves',
    'l-bike',
    'l-mountain',
    'l-music-2',
    'l-guitar',
    'l-trophy',
  ];

  /// 旧数据 emoji → Lucide 图标 id
  static const Map<String, String> _emojiToIcon = {
    '🏃': 'l-footprints',
    '📚': 'l-book',
    '💧': 'l-droplet',
    '🧘': 'l-flower-2',
    '🎵': 'l-music',
    '🎨': 'l-palette',
    '💪': 'l-hand-fist',
    '📝': 'l-notebook-pen',
    '🧠': 'l-brain',
    '🎯': 'l-target',
    '📖': 'l-book-open',
    '🎮': 'l-gamepad-2',
    '🎬': 'l-clapperboard',
    '🏋️': 'l-dumbbell',
    '🏊': 'l-waves',
    '🚴': 'l-bike',
    '🧗': 'l-mountain',
    '🎹': 'l-music-2',
    '🎸': 'l-guitar',
    '🏆': 'l-trophy',
  };

  /// 解析打卡目标图标（支持新 id、旧 emoji 与异常值）
  static String habitIconName(String stored) {
    if (habitIcons.contains(stored)) return stored;
    if (stored.startsWith('l-')) return stored;
    final mapped = _emojiToIcon[stored];
    if (mapped != null) return mapped;
    return 'l-target';
  }

  // 兼容旧调用
  static String getCategoryIcon(String categoryName) =>
      categoryIconName(categoryName);
}
