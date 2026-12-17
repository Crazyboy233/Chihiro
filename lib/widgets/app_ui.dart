import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../constants/app_tokens.dart';
import 'app_background.dart';
import 'app_icon.dart';

/// 底部抽屉 / 弹窗遮罩（固定半透明黑，不随主题变）
const Color kSheetBarrierColor = Color(0x6B0E101E);

/// 统一字体权重/等宽数字辅助
TextStyle appText(
  BuildContext context, {
  double size = 14,
  FontWeight weight = FontWeight.w500,
  Color? color,
  double? letterSpacing,
  double? height,
  bool tabular = false,
}) {
  final t = context.tokens;
  return TextStyle(
    fontSize: size,
    fontWeight: weight,
    color: color ?? t.ink,
    letterSpacing: letterSpacing,
    height: height,
    fontFeatures: tabular ? const [FontFeature.tabularFigures()] : null,
  );
}

/// 页面通用外壳：背景 + 顶部安全区
class AppPage extends StatelessWidget {
  final Widget child;
  final bool safeTop;

  const AppPage({super.key, required this.child, this.safeTop = true});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: AppBackground(
        child: safeTop ? SafeArea(bottom: false, child: child) : child,
      ),
    );
  }
}

/// 顶栏：大标题 + 右侧动作（26px / 820，字距 -0.4）
class AppHeader extends StatelessWidget {
  final String title;
  final List<Widget> actions;
  final bool isBrand;
  final Widget? leading;

  const AppHeader({
    super.key,
    required this.title,
    this.actions = const [],
    this.isBrand = false,
    this.leading,
  });

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 50),
        child: Row(
          children: [
            if (leading != null) ...[leading!, const SizedBox(width: 10)],
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  fontSize: isBrand ? 24 : 26,
                  fontWeight: FontWeight.w800,
                  letterSpacing: isBrand ? -0.6 : -0.4,
                  color: t.ink,
                ),
              ),
            ),
            if (actions.isNotEmpty)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var i = 0; i < actions.length; i++) ...[
                    if (i > 0) const SizedBox(width: 8),
                    actions[i],
                  ],
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class AppIconBtn extends StatelessWidget {
  final String icon;
  final VoidCallback? onTap;
  final bool hasDot;
  final double size;
  final double iconSize;

  const AppIconBtn({
    super.key,
    required this.icon,
    this.onTap,
    this.hasDot = false,
    this.size = 36,
    this.iconSize = 18,
  });

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final box = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: t.isGlass ? t.xbtnBg : t.surface,
        shape: BoxShape.circle,
        border: !t.isGlass && t.cardBorder.a > 0
            ? Border.all(color: t.cardBorder)
            : null,
        boxShadow: t.isGlass ? t.xbtnShadow : t.shadowCard,
      ),
      child: Center(
        child: AppIcon(icon, size: iconSize, color: t.ink2),
      ),
    );
    final child = Stack(
      clipBehavior: Clip.none,
      children: [
        box,
        if (hasDot)
          Positioned(
            top: 7,
            right: 7,
            child: Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: t.primary,
                shape: BoxShape.circle,
                border: Border.all(color: t.surface, width: 2),
              ),
            ),
          ),
      ],
    );
    if (onTap == null) return child;
    return GestureDetector(onTap: onTap, behavior: HitTestBehavior.opaque, child: child);
  }
}

class AppGhostPill extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;

  const AppGhostPill({super.key, required this.label, this.onTap});

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final pill = Container(
      height: 34,
      padding: const EdgeInsets.symmetric(horizontal: 13),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: t.isGlass ? t.xbtnBg : t.surface,
        borderRadius: BorderRadius.circular(999),
        border: !t.isGlass && t.cardBorder.a > 0 ? Border.all(color: t.cardBorder) : null,
        boxShadow: t.isGlass ? t.xbtnShadow : t.shadowCard,
      ),
      child: Text(
        label,
        style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: t.ink),
      ),
    );
    if (onTap == null) return pill;
    return GestureDetector(onTap: onTap, child: pill);
  }
}

/// 统一卡片：普通材质白卡（或发丝线） / 玻璃材质毛玻璃渐变卡
class AppCard extends StatelessWidget {
  final Widget child;
  final double radius;
  final EdgeInsetsGeometry? padding;
  final VoidCallback? onTap;
  final Color? color;
  final bool clip;
  final bool useBlur;

  const AppCard({
    super.key,
    required this.child,
    this.radius = 20,
    this.padding,
    this.onTap,
    this.color,
    this.clip = false,
    this.useBlur = true,
  });

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final glass = t.isGlass;
    final blurOn = glass && AppEffects.glassBlurEnabled && useBlur;
    final borderColor = t.cardBorder;
    final hasBorder = borderColor.a > 0 || (t.themeId == 'mono' && !glass);
    final effectiveBorder = borderColor.a > 0 ? borderColor : t.line;
    final hasGlassGradient = color == null && blurOn && glass && t.cardGradient.isNotEmpty;
    final radiusBorder = BorderRadius.circular(radius);

    Widget? inner = child;
    if (padding != null) {
      inner = Padding(padding: padding!, child: child);
    }
    if (blurOn && glass) {
      inner = ClipRRect(
        borderRadius: radiusBorder,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: t.glassBlur, sigmaY: t.glassBlur),
          child: inner,
        ),
      );
    } else if (clip) {
      inner = ClipRRect(borderRadius: radiusBorder, child: inner);
    }

    Widget content = Container(
      decoration: BoxDecoration(
        color: color ??
            (hasGlassGradient
                ? null
                : (glass
                    ? (blurOn
                        ? t.cardColor
                        : (t.isDark ? t.surface : Colors.white.withValues(alpha: 0.88)))
                    : t.cardColor)),
        gradient: hasGlassGradient
            ? LinearGradient(
                begin: const Alignment(-0.7, -1),
                end: const Alignment(0.7, 1),
                colors: t.cardGradient,
              )
            : null,
        borderRadius: radiusBorder,
        border: hasBorder ? Border.all(color: effectiveBorder, width: 1) : null,
        boxShadow: glass ? t.cardShadow : t.shadowCard,
      ),
      child: inner,
    );

    if (onTap != null) {
      content = Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: radiusBorder,
          child: content,
        ),
      );
    }
    return content;
  }

}

/// 胶囊分段控件（周/月/年、支出/收入等）
class PillSegmented extends StatelessWidget {
  final List<String> options;
  final int selectedIndex;
  final ValueChanged<int> onChanged;
  final bool primaryStyle;
  final EdgeInsets padding;
  final EdgeInsets itemPadding;
  final double fontSize;

  const PillSegmented({
    super.key,
    required this.options,
    required this.selectedIndex,
    required this.onChanged,
    this.primaryStyle = false,
    this.padding = const EdgeInsets.all(3),
    this.itemPadding = const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    this.fontSize = 12,
  });

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: t.togBg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: List.generate(options.length, (i) {
          final on = i == selectedIndex;
          final bg = on
              ? (primaryStyle ? t.primary : t.segOnBg)
              : Colors.transparent;
          final fg = on
              ? (primaryStyle ? t.onPrimary : t.primary)
              : t.ink2;
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => onChanged(i),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              padding: itemPadding,
              decoration: BoxDecoration(
                color: bg,
                borderRadius: BorderRadius.circular(999),
                boxShadow: on
                    ? [
                        BoxShadow(
                          color: (primaryStyle ? t.primary : t.ink)
                              .withValues(alpha: 0.14),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ]
                    : null,
              ),
              child: Text(
                options[i],
                style: TextStyle(
                  fontSize: fontSize,
                  fontWeight: on ? FontWeight.w800 : FontWeight.w600,
                  color: fg,
                  height: 1.1,
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}

/// 主操作按钮（主色渐变）
class PrimaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  final double height;
  final bool loading;

  const PrimaryButton({
    super.key,
    required this.label,
    this.onTap,
    this.height = 50,
    this.loading = false,
  });

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: loading ? null : onTap,
      child: Opacity(
        opacity: loading ? 0.7 : 1,
        child: Container(
          height: height,
          width: double.infinity,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: t.fabColors.length >= 2
                  ? t.fabColors
                  : [t.primary, t.deep],
            ),
            borderRadius: BorderRadius.circular(18),
            boxShadow: t.btnShadow,
          ),
          child: Center(
            child: loading
                ? SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: t.onPrimary,
                    ),
                  )
                : Text(
                    label,
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.3,
                      color: t.onPrimary,
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}

/// 小型开关（44x26）
class AppSwitch extends StatelessWidget {
  final bool value;
  final ValueChanged<bool> onChanged;

  const AppSwitch({super.key, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return GestureDetector(
      onTap: () => onChanged(!value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        width: 44,
        height: 26,
        decoration: BoxDecoration(
          color: value ? t.primary : t.switchTrack,
          borderRadius: BorderRadius.circular(999),
        ),
        child: AnimatedAlign(
          duration: const Duration(milliseconds: 150),
          alignment: value ? Alignment.centerRight : Alignment.centerLeft,
          child: Padding(
            padding: const EdgeInsets.all(3),
            child: Container(
              width: 20,
              height: 20,
              decoration: const BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Color(0x331E2250),
                    blurRadius: 5,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 表单圆角关闭/返回按钮
class AppXButton extends StatelessWidget {
  final String icon;
  final VoidCallback? onTap;

  const AppXButton({super.key, this.icon = 'i-x', this.onTap});

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return GestureDetector(
      onTap: onTap ?? () => Navigator.maybePop(context),
      behavior: HitTestBehavior.opaque,
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: t.isGlass ? t.xbtnBg : t.surface,
          shape: BoxShape.circle,
          border: !t.isGlass && t.cardBorder.a > 0 ? Border.all(color: t.cardBorder) : null,
          boxShadow: t.isGlass ? t.xbtnShadow : t.shadowCard,
        ),
        child: Center(child: AppIcon(icon, size: 17, color: t.ink, strokeWidth: 2.1)),
      ),
    );
  }
}

/// 分组标题（小号灰字）
class AppSectionLabel extends StatelessWidget {
  final String text;
  final EdgeInsetsGeometry padding;

  const AppSectionLabel(
    this.text, {
    super.key,
    this.padding = const EdgeInsets.fromLTRB(22, 2, 22, 5),
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
      child: Text(
        text,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.3,
          color: context.tokens.ink3,
        ),
      ),
    );
  }
}

/// 底部抽屉容器
class AppSheet extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;

  const AppSheet({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(18, 10, 18, 26),
  });

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final glass = t.isGlass;
    final blurOn = glass && AppEffects.glassBlurEnabled;
    final hasGradient = glass && t.cardGradient.isNotEmpty && blurOn;
    final content = Padding(
      padding: padding,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 40,
            height: 4,
            margin: const EdgeInsets.only(bottom: 14),
            decoration: BoxDecoration(
              color: t.line,
              borderRadius: BorderRadius.circular(3),
            ),
          ),
          Flexible(child: child),
        ],
      ),
    );
    Widget inner = content;
    if (hasGradient) {
      inner = ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: t.glassBlur, sigmaY: t.glassBlur),
          child: content,
        ),
      );
    }
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: glass && !hasGradient
            ? (t.isDark ? t.surface : Colors.white.withValues(alpha: 0.9))
            : (glass ? null : t.surface),
        gradient: hasGradient
            ? LinearGradient(
                begin: const Alignment(-0.7, -1),
                end: const Alignment(0.7, 1),
                colors: t.cardGradient,
              )
            : null,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
        border: glass ? Border.all(color: t.cardBorder) : null,
        boxShadow: const [
          BoxShadow(
            color: Color(0x3D0A0C1E),
            blurRadius: 50,
            offset: Offset(0, -18),
          ),
        ],
      ),
      child: SafeArea(top: false, child: inner),
    );
  }

}

Future<T?> showAppSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: kSheetBarrierColor,
    builder: (ctx) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
      child: builder(ctx),
    ),
  );
}

/// 通用深色遮罩确认弹窗
Future<bool> showAppConfirm(
  BuildContext context, {
  required String title,
  String? message,
  String confirmLabel = '确定',
  String cancelLabel = '取消',
  bool danger = false,
}) async {
  final t = context.tokens;
  final res = await showDialog<bool>(
    context: context,
    barrierColor: kSheetBarrierColor,
    builder: (ctx) => Dialog(
      backgroundColor: t.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: t.ink,
              ),
            ),
            if (message != null) ...[
              const SizedBox(height: 8),
              Text(
                message,
                style: TextStyle(fontSize: 13.5, height: 1.5, color: t.ink2),
              ),
            ],
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: Text(cancelLabel, style: TextStyle(color: t.ink2)),
                ),
                const SizedBox(width: 4),
                TextButton(
                  onPressed: () => Navigator.pop(ctx, true),
                  child: Text(
                    confirmLabel,
                    style: TextStyle(
                      color: danger ? t.error : t.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
  return res ?? false;
}

/// 通用输入弹窗（重命名 / 修改用户名 / 新建账本等）
Future<String?> showAppInputDialog(
  BuildContext context, {
  required String title,
  required String label,
  String? hint,
  String? initialValue,
  String confirmLabel = '确定',
}) async {
  final t = context.tokens;
  final ctrl = TextEditingController(text: initialValue ?? '');
  final res = await showDialog<String>(
    context: context,
    barrierColor: kSheetBarrierColor,
    builder: (ctx) => Dialog(
      backgroundColor: t.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: t.ink),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: ctrl,
              autofocus: true,
              decoration: InputDecoration(labelText: label, hintText: hint),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: Text('取消', style: TextStyle(color: t.ink2)),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
                  child: Text(
                    confirmLabel,
                    style: TextStyle(color: t.primary, fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
  ctrl.dispose();
  if (res == null) return null;
  return res.trim().isEmpty ? null : res.trim();
}
