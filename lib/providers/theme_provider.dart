import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../constants/app_tokens.dart';

class ThemeProvider extends ChangeNotifier {
  static const _modeKey = 'theme_mode';
  static const _idKey = 'theme_id';
  static const _materialPrefix = 'theme_material_';

  String _themeId = 'indigo';
  ThemeMode _themeMode = ThemeMode.system;
  final Map<String, AppMaterial> _materials = {};

  /// 当前主题 id（indigo/mono/sea/celadon/berry/roast/glass）
  String get themeId => _themeId;

  ThemeMode get themeMode => _themeMode;

  String get themeName => AppTokens.themeName(_themeId);

  /// 指定主题已保存的材质；未保存时取默认（琉璃默认玻璃，其余普通）
  AppMaterial materialFor(String id) =>
      _materials[id] ?? AppTokens.defaultMaterial(id);

  AppMaterial get material => materialFor(_themeId);

  String get materialLabel => material == AppMaterial.glass ? '玻璃' : '普通';

  /// 当前主题模式的显示名称
  String get modeLabel {
    switch (_themeMode) {
      case ThemeMode.light:
        return '浅色';
      case ThemeMode.dark:
        return '深色';
      case ThemeMode.system:
        return '跟随系统';
    }
  }

  /// 「我的」页外观入口副文案，如「靛紫 · 浅色」
  String get appearanceLabel => appearanceLabelFor(Brightness.light);

  /// 结合系统亮度解析实际深浅，返回如「靛紫 · 浅色」/「琉璃 · 玻璃 · 深色」
  String appearanceLabelFor(Brightness platformBrightness) {
    final bool dark;
    switch (_themeMode) {
      case ThemeMode.light:
        dark = false;
      case ThemeMode.dark:
        dark = true;
      case ThemeMode.system:
        dark = platformBrightness == Brightness.dark;
    }
    final mat = material == AppMaterial.glass ? ' · 玻璃' : '';
    return '$themeName$mat · ${dark ? '深色' : '浅色'}';
  }

  /// 当前主题在浅色 / 深色下的令牌
  AppTokens tokensFor({required bool dark}) => AppTokens.resolve(
        themeId: _themeId,
        material: material,
        dark: dark,
      );

  /// 预览任意主题的令牌
  AppTokens previewTokens(
    String id, {
    required bool dark,
    AppMaterial? material,
  }) =>
      AppTokens.resolve(
        themeId: id,
        material: material ?? materialFor(id),
        dark: dark,
      );

  /// 从本地持久化存储加载主题偏好
  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();

    final savedId = prefs.getString(_idKey);
    if (savedId != null && AppTokens.themeNames.containsKey(savedId)) {
      _themeId = savedId;
    }

    final index = prefs.getInt(_modeKey) ?? ThemeMode.system.index;
    _themeMode = ThemeMode.values[index.clamp(0, ThemeMode.values.length - 1)];

    for (final id in AppTokens.themeIds) {
      final saved = prefs.getString('$_materialPrefix$id');
      if (saved == 'glass') {
        _materials[id] = AppMaterial.glass;
      } else if (saved == 'normal') {
        _materials[id] = AppMaterial.normal;
      }
    }
    notifyListeners();
  }

  /// 切换主题并持久化
  Future<void> setThemeId(String id) async {
    if (!AppTokens.themeNames.containsKey(id) || _themeId == id) return;
    _themeId = id;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_idKey, id);
  }

  /// 切换深浅模式并持久化
  Future<void> setThemeMode(ThemeMode mode) async {
    if (_themeMode == mode) return;
    _themeMode = mode;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_modeKey, mode.index);
  }

  /// 切换当前主题的材质（普通 / 玻璃）并持久化
  Future<void> setMaterial(AppMaterial material) async {
    if (this.material == material) return;
    _materials[_themeId] = material;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      '$_materialPrefix$_themeId',
      material == AppMaterial.glass ? 'glass' : 'normal',
    );
  }
}
