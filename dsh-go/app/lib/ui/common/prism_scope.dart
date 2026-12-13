// FlClash 的组件（开关、菜单、输入框）画在 prism_ui 自己的主题上，而不是
// Material 的 Theme。dsh 的配色已经定型，所以这里把 Material 的 ColorScheme
// 逐个角色抄进 prism_ui 的 ColorScheme，再包一层它自己的 Theme。
//
// 不抄的话 prism_ui 会退回到内置的浅色 fallback（Theme.of 的默认值），
// 颜色跟 dsh 完全不搭。

import 'package:flutter/material.dart';
import 'package:prism_ui/prism_ui.dart' as prism;

/// 让 [child] 里从 FlClash 搬来的组件用 dsh 的配色。
class PrismScope extends StatelessWidget {
  const PrismScope({super.key, required this.child});

  final Widget child;

  /// dsh 的 Material 配色 → prism_ui 的配色，同名角色一一对应。
  static prism.ColorScheme schemeOf(ColorScheme s) => prism.ColorScheme(
    brightness: s.brightness,
    primary: s.primary,
    onPrimary: s.onPrimary,
    primaryContainer: s.primaryContainer,
    onPrimaryContainer: s.onPrimaryContainer,
    primaryFixed: s.primaryFixed,
    primaryFixedDim: s.primaryFixedDim,
    onPrimaryFixed: s.onPrimaryFixed,
    onPrimaryFixedVariant: s.onPrimaryFixedVariant,
    secondary: s.secondary,
    onSecondary: s.onSecondary,
    secondaryContainer: s.secondaryContainer,
    onSecondaryContainer: s.onSecondaryContainer,
    secondaryFixed: s.secondaryFixed,
    secondaryFixedDim: s.secondaryFixedDim,
    onSecondaryFixed: s.onSecondaryFixed,
    onSecondaryFixedVariant: s.onSecondaryFixedVariant,
    tertiary: s.tertiary,
    onTertiary: s.onTertiary,
    tertiaryContainer: s.tertiaryContainer,
    onTertiaryContainer: s.onTertiaryContainer,
    tertiaryFixed: s.tertiaryFixed,
    tertiaryFixedDim: s.tertiaryFixedDim,
    onTertiaryFixed: s.onTertiaryFixed,
    onTertiaryFixedVariant: s.onTertiaryFixedVariant,
    error: s.error,
    onError: s.onError,
    errorContainer: s.errorContainer,
    onErrorContainer: s.onErrorContainer,
    surface: s.surface,
    onSurface: s.onSurface,
    surfaceDim: s.surfaceDim,
    surfaceBright: s.surfaceBright,
    surfaceContainerLowest: s.surfaceContainerLowest,
    surfaceContainerLow: s.surfaceContainerLow,
    surfaceContainer: s.surfaceContainer,
    surfaceContainerHigh: s.surfaceContainerHigh,
    surfaceContainerHighest: s.surfaceContainerHighest,
    onSurfaceVariant: s.onSurfaceVariant,
    outline: s.outline,
    outlineVariant: s.outlineVariant,
    shadow: s.shadow,
    scrim: s.scrim,
    inverseSurface: s.inverseSurface,
    onInverseSurface: s.onInverseSurface,
    inversePrimary: s.inversePrimary,
    surfaceTint: s.surfaceTint,
  );

  @override
  Widget build(BuildContext context) => prism.Theme(
    data: prism.ThemeData(
      colorScheme: schemeOf(Theme.of(context).colorScheme),
    ),
    child: child,
  );
}
