import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../constants/app_tokens.dart';

/// 玻璃材质能力开关：低端机可关闭模糊与噪点，改用 88% 不透明底降级。
class AppEffects {
  AppEffects._();

  static bool glassBlurEnabled = true;
}

/// 全局页面背景：普通材质为纯色底，玻璃材质为冷光渐变底 + 主题色晕光。
class AppBackground extends StatelessWidget {
  final Widget child;
  final bool solid;

  const AppBackground({
    super.key,
    required this.child,
    this.solid = false,
  });

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    if (!t.isGlass || solid) {
      return ColoredBox(color: t.bg, child: child);
    }
    if (!AppEffects.glassBlurEnabled) {
      return ColoredBox(
        color: t.isDark ? t.surface : t.bg,
        child: child,
      );
    }

    final baseColors = t.bgGradient.length > 1
        ? t.bgGradient
        : <Color>[t.bg, t.bg];

    return Stack(
      children: [
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: baseColors,
              ),
            ),
          ),
        ),
        if (t.bgGlows.isNotEmpty)
          Positioned(
            top: -120,
            left: -100,
            width: 430,
            height: 330,
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    t.bgGlows[0],
                    t.bgGlows[0].withValues(alpha: 0),
                  ],
                ),
              ),
            ),
          ),
        if (t.bgGlows.length > 1)
          Positioned(
            top: 160,
            right: -140,
            width: 420,
            height: 380,
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    t.bgGlows[1],
                    t.bgGlows[1].withValues(alpha: 0),
                  ],
                ),
              ),
            ),
          ),
        if (t.bgGlows.length > 2)
          Positioned(
            bottom: -140,
            right: -120,
            width: 390,
            height: 360,
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    t.bgGlows[2],
                    t.bgGlows[2].withValues(alpha: 0),
                  ],
                ),
              ),
            ),
          ),
        Positioned.fill(child: child),
      ],
    );
  }
}

/// 统一卡片容器：根据当前主题 / 材质渲染普通卡片或毛玻璃卡片。
class AppCardSurface extends StatelessWidget {
  final Widget child;
  final double radius;
  final EdgeInsetsGeometry? padding;
  final VoidCallback? onTap;

  const AppCardSurface({
    super.key,
    required this.child,
    this.radius = 20,
    this.padding,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final borderColor = t.isGlass ? t.cardBorder : t.line;
    final hasBorder = borderColor.a > 0;

    final useBlur = t.isGlass && AppEffects.glassBlurEnabled;
    Widget content = Container(
      decoration: BoxDecoration(
        color: t.isGlass && !useBlur
            ? (t.isDark ? t.surface : Colors.white.withValues(alpha: 0.88))
            : (t.isGlass && t.cardGradient.isEmpty ? t.surface : t.cardColor),
        gradient: useBlur && t.isGlass && t.cardGradient.isNotEmpty
            ? LinearGradient(
                begin: const Alignment(-0.7, -1),
                end: const Alignment(0.7, 1),
                colors: t.cardGradient,
              )
            : null,
        borderRadius: BorderRadius.circular(radius),
        border: hasBorder ? Border.all(color: borderColor, width: 1) : null,
        boxShadow: t.isGlass ? t.cardShadow : t.shadowCard,
      ),
      padding: padding,
      child: child,
    );

    if (useBlur) {
      content = ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: BackdropFilter(
          filter: ImageFilter.blur(
            sigmaX: t.glassBlur,
            sigmaY: t.glassBlur,
          ),
          child: content,
        ),
      );
    }

    if (onTap != null) {
      content = Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(radius),
          child: content,
        ),
      );
    }

    return content;
  }
}
