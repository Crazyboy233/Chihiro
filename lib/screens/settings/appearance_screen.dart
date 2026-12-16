import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../constants/app_tokens.dart';
import '../../providers/theme_provider.dart';
import '../../widgets/app_background.dart';

class AppearanceScreen extends StatelessWidget {
  const AppearanceScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final themeProvider = context.watch<ThemeProvider>();
    final t = context.tokens;
    final platformBrightness = MediaQuery.platformBrightnessOf(context);
    final effectiveDark = switch (themeProvider.themeMode) {
      ThemeMode.light => false,
      ThemeMode.dark => true,
      ThemeMode.system => platformBrightness == Brightness.dark,
    };

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: AppBackground(
        child: SafeArea(
          child: Column(
            children: [
              _buildTopBar(context, t),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 6, 20, 28),
                  children: [
                    _sectionTitle(t, '深浅模式'),
                    const SizedBox(height: 10),
                    _buildModeTiles(context, themeProvider, t),
                    const SizedBox(height: 24),
                    _sectionTitle(t, '主题色'),
                    const SizedBox(height: 10),
                    _buildThemeGrid(
                      context,
                      themeProvider,
                      t,
                      effectiveDark: effectiveDark,
                    ),
                    const SizedBox(height: 24),
                    _sectionTitle(t, '材质'),
                    const SizedBox(height: 10),
                    _buildMaterialTiles(context, themeProvider, t),
                    const SizedBox(height: 26),
                    Center(
                      child: Text(
                        '切换后立即应用到全部页面',
                        style: TextStyle(
                          fontSize: 12,
                          color: t.ink3,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTopBar(BuildContext context, AppTokens t) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      child: Row(
        children: [
          _CircleButton(
            icon: Icons.arrow_back,
            onTap: () => Navigator.of(context).maybePop(),
          ),
          const Expanded(
            child: Center(
              child: Text(
                '外观',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
              ),
            ),
          ),
          const SizedBox(width: 42),
        ],
      ),
    );
  }

  Widget _sectionTitle(AppTokens t, String title) {
    return Text(
      title,
      style: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w700,
        color: t.ink,
        letterSpacing: 0.2,
      ),
    );
  }

  Widget _buildModeTiles(
    BuildContext context,
    ThemeProvider provider,
    AppTokens t,
  ) {
    final options = <(ThemeMode, String, IconData)>[
      (ThemeMode.light, '浅色', Icons.light_mode_outlined),
      (ThemeMode.dark, '深色', Icons.dark_mode_outlined),
      (ThemeMode.system, '跟随系统', Icons.settings_suggest_outlined),
    ];

    return Row(
      children: [
        for (var i = 0; i < options.length; i++) ...[
          if (i > 0) const SizedBox(width: 10),
          Expanded(
            child: _OptionTile(
              label: options[i].$2,
              icon: options[i].$3,
              selected: provider.themeMode == options[i].$1,
              onTap: () => provider.setThemeMode(options[i].$1),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildThemeGrid(
    BuildContext context,
    ThemeProvider provider,
    AppTokens t, {
    required bool effectiveDark,
  }) {
    final normalThemes = AppTokens.themeIds.where((id) => id != 'glass').toList();

    return Column(
      children: [
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 0.82,
          ),
          itemCount: normalThemes.length,
          itemBuilder: (context, index) {
            final id = normalThemes[index];
            return _ThemeCard(
              id: id,
              previewTokens: provider.previewTokens(id, dark: effectiveDark),
              selected: provider.themeId == id,
              onTap: () => provider.setThemeId(id),
              compact: true,
            );
          },
        ),
        const SizedBox(height: 12),
        _ThemeCard(
          id: 'glass',
          previewTokens: provider.previewTokens('glass', dark: effectiveDark),
          selected: provider.themeId == 'glass',
          onTap: () => provider.setThemeId('glass'),
          compact: false,
        ),
      ],
    );
  }

  Widget _buildMaterialTiles(
    BuildContext context,
    ThemeProvider provider,
    AppTokens t,
  ) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _MaterialTile(
                label: '普通',
                caption: '纯色底 · 实色卡片',
                selected: provider.material == AppMaterial.normal,
                preview: _MaterialPreview(
                  isGlass: false,
                  tokens: provider.previewTokens(
                    provider.themeId,
                    dark: t.isDark,
                    material: AppMaterial.normal,
                  ),
                ),
                onTap: () => provider.setMaterial(AppMaterial.normal),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _MaterialTile(
                label: '玻璃',
                caption: '半透明毛玻璃 · 模糊高光',
                selected: provider.material == AppMaterial.glass,
                preview: _MaterialPreview(
                  isGlass: true,
                  tokens: provider.previewTokens(
                    provider.themeId,
                    dark: t.isDark,
                    material: AppMaterial.glass,
                  ),
                ),
                onTap: () => provider.setMaterial(AppMaterial.glass),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Align(
          alignment: Alignment.centerLeft,
          child: Text(
            '琉璃默认玻璃；其余 6 套可自由切换，布局与尺寸保持一致。',
            style: TextStyle(fontSize: 11.5, color: t.ink3),
          ),
        ),
      ],
    );
  }
}

class _CircleButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _CircleButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: t.xbtnBg,
            shape: BoxShape.circle,
            border: t.xbtnBorder.a > 0
                ? Border.all(color: t.xbtnBorder, width: 1)
                : null,
            boxShadow: t.isGlass ? t.xbtnShadow : null,
          ),
          child: Icon(icon, size: 20, color: t.ink),
        ),
      ),
    );
  }
}

class _OptionTile extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _OptionTile({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
          decoration: BoxDecoration(
            color: selected ? t.soft : t.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected ? t.primary : t.line,
              width: selected ? 2 : 1,
            ),
            boxShadow: t.isGlass ? t.shadowCard : null,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 22, color: selected ? t.primary : t.ink2),
              const SizedBox(height: 6),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected ? t.primary : t.ink2,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ThemeCard extends StatelessWidget {
  final String id;
  final AppTokens previewTokens;
  final bool selected;
  final VoidCallback onTap;
  final bool compact;

  const _ThemeCard({
    required this.id,
    required this.previewTokens,
    required this.selected,
    required this.onTap,
    required this.compact,
  });

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final name = AppTokens.themeName(id);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: t.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: selected ? t.primary : t.line,
              width: selected ? 2 : 1,
            ),
            boxShadow: t.isGlass ? t.shadowCard : null,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (compact)
                Expanded(child: _MiniHomePreview(tokens: previewTokens))
              else
                SizedBox(
                  height: 150,
                  width: double.infinity,
                  child: _MiniHomePreview(tokens: previewTokens),
                ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      color: previewTokens.primary,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: previewTokens.line,
                        width: 1,
                      ),
                    ),
                  ),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: compact ? 13.5 : 14,
                        fontWeight: FontWeight.w700,
                        color: t.ink,
                      ),
                    ),
                  ),
                  if (id == 'glass')
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: Text(
                        '玻璃基准',
                        style: TextStyle(
                          fontSize: 10.5,
                          color: t.ink3,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  if (selected)
                    Container(
                      width: 20,
                      height: 20,
                      decoration: BoxDecoration(
                        color: t.primary,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.check,
                        size: 13,
                        color: t.onPrimary,
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MiniHomePreview extends StatelessWidget {
  final AppTokens tokens;

  const _MiniHomePreview({required this.tokens});

  @override
  Widget build(BuildContext context) {
    final t = tokens;
    final bgColors = t.bgGradient.length > 1
        ? t.bgGradient
        : <Color>[t.bg, t.bg];

    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Stack(
        fit: StackFit.expand,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: bgColors,
              ),
            ),
          ),
          if (t.bgGlows.isNotEmpty)
            Positioned(
              top: -28,
              right: -20,
              width: 110,
              height: 90,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      t.bgGlows.first.withValues(alpha: 0.85),
                      t.bgGlows.first.withValues(alpha: 0),
                    ],
                  ),
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  height: 34,
                  decoration: BoxDecoration(
                    color: t.isGlass ? null : t.heroColors.first,
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: t.isGlass
                          ? t.heroColors
                          : (t.heroColors.length >= 2
                              ? t.heroColors
                              : [t.heroColors.first, t.heroColors.first]),
                    ),
                    borderRadius: BorderRadius.circular(10),
                    border: t.isGlass
                        ? Border.all(color: t.heroBorder, width: 1)
                        : null,
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 6,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 36,
                        height: 5,
                        decoration: BoxDecoration(
                          color: (t.isGlass ? t.ink : t.onPrimary)
                              .withValues(alpha: 0.55),
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Container(
                        width: 64,
                        height: 8,
                        decoration: BoxDecoration(
                          color: t.isGlass ? t.ink : t.onPrimary,
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      color: t.isGlass
                          ? (t.cardGradient.isNotEmpty
                              ? t.cardGradient.first
                              : t.surface)
                          : t.cardColor,
                      borderRadius: BorderRadius.circular(10),
                      border: t.isGlass
                          ? Border.all(color: t.cardBorder, width: 1)
                          : Border.all(color: t.line, width: 1),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 6,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 10,
                              height: 10,
                              decoration: BoxDecoration(
                                color: t.soft,
                                borderRadius: BorderRadius.circular(3),
                              ),
                            ),
                            const SizedBox(width: 5),
                            Expanded(
                              child: Container(
                                height: 5,
                                decoration: BoxDecoration(
                                  color: t.ink.withValues(alpha: 0.55),
                                  borderRadius: BorderRadius.circular(3),
                                ),
                              ),
                            ),
                            const SizedBox(width: 5),
                            Container(
                              width: 18,
                              height: 5,
                              decoration: BoxDecoration(
                                color: t.expense,
                                borderRadius: BorderRadius.circular(3),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 5),
                        Row(
                          children: [
                            Container(
                              width: 10,
                              height: 10,
                              decoration: BoxDecoration(
                                color: t.soft,
                                borderRadius: BorderRadius.circular(3),
                              ),
                            ),
                            const SizedBox(width: 5),
                            Expanded(
                              child: Container(
                                height: 5,
                                decoration: BoxDecoration(
                                  color: t.ink.withValues(alpha: 0.35),
                                  borderRadius: BorderRadius.circular(3),
                                ),
                              ),
                            ),
                            const SizedBox(width: 5),
                            Container(
                              width: 18,
                              height: 5,
                              decoration: BoxDecoration(
                                color: t.income,
                                borderRadius: BorderRadius.circular(3),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MaterialTile extends StatelessWidget {
  final String label;
  final String caption;
  final bool selected;
  final Widget preview;
  final VoidCallback onTap;

  const _MaterialTile({
    required this.label,
    required this.caption,
    required this.selected,
    required this.preview,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: selected ? t.soft : t.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected ? t.primary : t.line,
              width: selected ? 2 : 1,
            ),
            boxShadow: t.isGlass ? t.shadowCard : null,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(height: 46, width: double.infinity, child: preview),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      label,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: selected ? t.primary : t.ink,
                      ),
                    ),
                  ),
                  if (selected)
                    Icon(Icons.check_circle, size: 18, color: t.primary),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                caption,
                style: TextStyle(fontSize: 11, color: t.ink3),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MaterialPreview extends StatelessWidget {
  final bool isGlass;
  final AppTokens tokens;

  const _MaterialPreview({required this.isGlass, required this.tokens});

  @override
  Widget build(BuildContext context) {
    final t = tokens;
    final bgColors = isGlass && t.bgGradient.length > 1
        ? t.bgGradient
        : <Color>[t.bg, t.bg];
    final cardColors = isGlass && t.cardGradient.isNotEmpty
        ? t.cardGradient
        : <Color>[t.cardColor, t.cardColor];

    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: bgColors,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: cardColors,
              ),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: isGlass ? t.cardBorder : t.line,
                width: 1,
              ),
              boxShadow: isGlass ? t.cardShadow : const [],
            ),
            child: Row(
              children: [
                const SizedBox(width: 8),
                Container(
                  width: 18,
                  height: 5,
                  decoration: BoxDecoration(
                    color: t.primary,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
                const SizedBox(width: 5),
                Container(
                  width: 28,
                  height: 5,
                  decoration: BoxDecoration(
                    color: t.ink.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
