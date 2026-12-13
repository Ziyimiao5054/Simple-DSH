// 页面背景：深色模式纯黑，浅色模式纯白。
//
// 这里原本是主题包的动态背景、壁纸、纹理与光晕引擎（1,614 行）。壁纸与主题包
// 都已删除，背景只剩底色，所以整个文件重写成极简版本。`BackdropVeil` 保留，
// 它让列表内容在底部（或顶部）栏后面淡出到底色。

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// 页面背景：深色一层近黑，浅色一层浅灰，都取 FlClash 的层级色。
class AppBackdrop extends StatelessWidget {
  const AppBackdrop({super.key, required this.child, this.glow = true});

  final Widget child;

  /// 旧参数：纯色背景没有光晕，保留只为调用点不必逐个改。
  final bool glow;

  /// 浅色页面背景：FlClash 的 `surfaceContainer`（#F0EDF0）。
  /// 纯白太亮，玻璃与卡片压在上面没有层次；这层灰让它们浮起来。
  static const lightGray = Color(0xFFF0EDF0);

  /// 深色页面背景：FlClash 的 `surface`（#131315）。
  /// 纯黑会把玻璃的边缘光吃掉——它需要一点底色才显得出层次。
  static const darkGray = Color(0xFF131315);

  /// 当前背景色。遮罩与整页底都用它。
  static Color colorOf(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? darkGray : lightGray;

  @override
  Widget build(BuildContext context) => ColoredBox(color: colorOf(context), child: child);
}

/// 列表内容在浮动控件后面淡出到底色：从 [solidHeight] 实心，往下（顶部版往上）
/// [feather] 渐隐到透明。
class BackdropVeil extends StatelessWidget {
  const BackdropVeil({
    super.key,
    required this.solidHeight,
    this.feather = 14,
    this.glow = true,
    this.progressiveBlur = false,
    this.blurSigma = 8,
  }) : fromTop = false;

  /// 顶部版：从顶边往下实心，再往下渐隐（页面顶栏后面）。
  BackdropVeil.top({
    super.key,
    required double height,
    this.feather = 14,
    this.glow = true,
    this.progressiveBlur = false,
    this.blurSigma = 8,
  }) : solidHeight = _FixedHeight(height),
       fromTop = true;

  /// 从底边往上实心的高度，由页面布局写入。
  final ValueListenable<double> solidHeight;

  /// 实心区之外的淡出高度。
  final double feather;

  /// 旧参数：纯色背景没有光晕。
  final bool glow;

  /// 旧参数：不再叠渐进模糊。
  final bool progressiveBlur;

  /// 旧参数。
  final double blurSigma;

  /// 顶部版。
  final bool fromTop;

  @override
  Widget build(BuildContext context) {
    final color = AppBackdrop.colorOf(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final page = constraints.maxHeight.isFinite ? constraints.maxHeight : 0.0;
        return ValueListenableBuilder<double>(
          valueListenable: solidHeight,
          builder: (context, height, _) {
            final solid = height.isFinite && height > 0 ? height : 0.0;
            // 实心到「羽化起点」，再羽化到透明；都按页面的实际高度换算。
            final a = page <= 0 ? 1.0 : (solid / page).clamp(0.0, 1.0);
            final b = page <= 0 ? 1.0 : ((solid + feather) / page).clamp(0.0, 1.0);
            final colors = b <= a
                ? [color, color.withValues(alpha: 0)]
                : [color, color, color.withValues(alpha: 0)];
            final stops = b <= a ? [a, 1.0] : [0.0, a, b];
            return IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: fromTop ? Alignment.topCenter : Alignment.bottomCenter,
                    end: fromTop ? Alignment.bottomCenter : Alignment.topCenter,
                    colors: colors,
                    stops: stops,
                  ),
                ),
                child: const SizedBox.expand(),
              ),
            );
          },
        );
      },
    );
  }
}

/// 一个不变的 [ValueListenable]（[BackdropVeil.top] 的固定高度）。
class _FixedHeight implements ValueListenable<double> {
  const _FixedHeight(this.value);

  @override
  final double value;

  @override
  void addListener(VoidCallback listener) {}

  @override
  void removeListener(VoidCallback listener) {}
}
