// 全站统一的玻璃按钮：形状、尺寸、内容之外的一切都在这里。
//
// 三层结构，都复用已有实现：
//   Pressable(growth: 1)   ← FlClash 的弹性（按下鼓起来）
//     LiquidGlass          ← prism_ui 的 shader 玻璃（折射/斜面/色散/边缘光）
//       尺寸约束 + 内容
//
// 三档性能由外层 `LiquidGlassScope` 决定（见 app.dart 的 LabGlass）：
//   GlassMode.none     → 不画玻璃，用不透明填充
//   GlassMode.standard → standard 档：不分离色散，整块用雾化
//   GlassMode.ultra    → ultra 档：完整光学（色散 + 折射 + 边缘光）

import 'package:flutter/material.dart';
import 'package:prism_ui/navigation_dock.dart' show ElasticPress;
import 'package:prism_ui/prism_ui.dart' show LiquidGlass, LiquidGlassStyle;

import '../../themes/surfaces.dart' show GlassMode, GlassStyle, GlassTier;
import '../theme/glass.dart' show GlassSurface;
import '../common/pressable.dart';
import '../../feel/feel.dart';

/// 形状。
enum GlassButtonShape { circle, stadium, rounded }

/// 尺寸档，与 FlClash 的 TonalButtonSize 对齐。
enum GlassButtonSize {
  /// 32dp / 图标 20：行内小键。
  compact(32, 20),

  /// 36dp / 图标 20：区块里的一组。
  section(36, 20),

  /// 44dp / 图标 24：顶栏与底栏。
  bar(44, 24);

  const GlassButtonSize(this.height, this.icon);

  final double height;
  final double icon;
}

/// 语气：普通、强调（主色）、危险。
enum GlassButtonTone { normal, prominent, danger }

class GlassButton extends StatelessWidget {
  const GlassButton({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.shape = GlassButtonShape.stadium,
    this.size = GlassButtonSize.bar,
    this.tone = GlassButtonTone.normal,
    this.selected = false,
    this.tooltip,
    this.semanticLabel,
    this.padding,
    this.autoHeight = false,
    this.glass = true,
  });

  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final GlassButtonShape shape;
  final GlassButtonSize size;
  final GlassButtonTone tone;

  /// 选中态：填充偏向主色。
  final bool selected;
  final String? tooltip;
  final String? semanticLabel;

  /// 胶囊的左右内边距（圆的忽略）。
  final EdgeInsetsGeometry? padding;

  /// 高度随内容（标题胶囊那种多行内容），不套固定高度。
  final bool autoHeight;

  /// 套不套玻璃。悬在滚动内容上、每帧都要重采样背景的按钮传 false：
  /// 它们用不透明填充，省掉一次逐像素采样。
  final bool glass;

  bool get _round => shape == GlassButtonShape.circle;

  BorderRadius get _radius => switch (shape) {
    GlassButtonShape.circle => BorderRadius.circular(size.height),
    GlassButtonShape.stadium => BorderRadius.circular(size.height),
    GlassButtonShape.rounded => BorderRadius.circular(size.height * 0.32),
  };

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final enabled = onTap != null;
    final style = glassButtonStyle(scheme, tone: tone, selected: selected);

    Widget content = autoHeight
        ? IconTheme.merge(data: IconThemeData(size: size.icon), child: child)
        : SizedBox(
            height: size.height,
            child: Center(
              widthFactor: 1,
              child: IconTheme.merge(data: IconThemeData(size: size.icon), child: child),
            ),
          );
    if (_round && !autoHeight) {
      content = SizedBox.square(dimension: size.height, child: Center(child: child));
    } else if (padding != null) {
      content = Padding(padding: padding!, child: content);
    }

    // 不渲染折射时仍保留描边、边缘光与高光：退回 GlassSurface 并关掉模糊，
    // 而不是退化成一块纯色（那样按压里的层次就全没了）。
    Widget surface = glass
        ? LiquidGlass(style: style, borderRadius: _radius, steadyFrost: true, child: content)
        : GlassSurface(
            tier: GlassTier.chrome,
            style: fallbackStyle(scheme, tone: tone, selected: selected),
            blur: false,
            borderRadius: _radius,
            child: content,
          );
    // 禁用态才套 Opacity，**可用态一层都不套**：OpacityLayer 会让 prism 把玻璃
    // 当成"离屏绘制"来收集，采样基准偏一层、还多一次合成 —— 按压实验室里那颗
    // 没有这层，通透度和手感都不一样。
    if (!enabled) surface = Opacity(opacity: 0.45, child: surface);

    // 实验室「玻璃 + 拉伸」的最终形态：ElasticPress 在外（按下鼓起、拖动
    // 拉扯、松手弹簧回弹），玻璃在内。ElasticPress 不自带点击，所以点击
    // 交给内层的 GestureDetector，语义标签也挂在这里。
    Widget button = ElasticPress(
      enabled: onTap != null || onLongPress != null,
      // 按住拖动时 LiquidGlass 的 shader 要逐帧重绘，拖动一长就掉帧：
      // 这里关掉拉扯（maxPull: 0），只留按下鼓起的静态形变。
      maxPull: 0,
      child: Semantics(
        button: onTap != null,
        label: semanticLabel ?? tooltip,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          // Pressable 点击时有一声轻震（Feel.tick），换成 ElasticPress 后要自己补回来。
          onTap: onTap == null
              ? null
              : () {
                  Feel.tick();
                  onTap!();
                },
          onLongPress: onLongPress,
          child: surface,
        ),
      ),
    );
    if (tooltip != null) button = Tooltip(message: tooltip!, child: button);
    return button;
  }
}

/// 按语气与选中态取一份玻璃样式。
///
/// 参数照 FlClash 的 `LiquidGlassStyle.regular`：浅色压暗背景、深色提亮，
/// 饱和度拉高让彩色背景透过来更艳，边缘光上下各一圈。
LiquidGlassStyle glassButtonStyle(
  ColorScheme scheme, {
  GlassButtonTone tone = GlassButtonTone.normal,
  bool selected = false,
}) {
  final dark = scheme.brightness == Brightness.dark;
  final base = tone == GlassButtonTone.danger ? scheme.error : scheme.primary;
  // 照 FlClash 的 `LiquidGlassStyle.regular`：**通透透镜**，不通雾化
  // （没有 haze），只有一层轻微 blur + 三层边缘光（rimTail / rimFocus / rimAdded）
  // 和一道发丝线。和按压实验室里那颗是同一套参数。
  if (selected) {
    return LiquidGlassStyle(
      tint: base.withValues(alpha: dark ? 0.62 : 0.54),
      contrast: dark ? -0.4 : 0.4,
      saturation: dark ? 2.84 : 2.08,
      rim: 0.28,
      rimWidth: 1.2,
      rimTail: 0.17,
      rimFocus: 1,
      rimAdded: 0.38,
      hairline: dark ? 0 : 0.25,
      hairlineSide: 0.75,
    );
  }
  return LiquidGlassStyle(
    tint: dark ? scheme.surface.withValues(alpha: 0.62) : Colors.white.withValues(alpha: 0.54),
    contrast: dark ? -0.4 : 0.4,
    saturation: dark ? 2.84 : 2.08,
    rim: 0.28,
    rimWidth: 1.2,
    rimTail: 0.17,
    rimFocus: 1,
    rimAdded: 0.38,
    hairline: dark ? 0 : 0.25,
    hairlineSide: 0.75,
  );
}

/// `glass: false` 时用的边缘样式：填充不透明、无模糊，但保留边缘光与细线，
/// 这样描边和按压的层次与真玻璃一致，只是不折射背后的内容。
GlassStyle fallbackStyle(
  ColorScheme scheme, {
  GlassButtonTone tone = GlassButtonTone.normal,
  bool selected = false,
}) {
  final dark = scheme.brightness == Brightness.dark;
  final base = tone == GlassButtonTone.danger ? scheme.error : scheme.primary;
  final fill = selected
      ? base.withValues(alpha: dark ? 0.55 : 0.75)
      : (dark ? scheme.surfaceContainerHigh : scheme.surfaceContainerLowest);
  return GlassStyle(
    fill: fill,
    fallbackFill: fill,
    hairline: dark ? scheme.onSurface.withValues(alpha: 0.16) : scheme.onSurface.withValues(alpha: 0.20),
    hairlineWidth: 1.0,
    // 扁平档不画顶边高光（FlClash 的面没有高光，只有一道描边）。
    rim: const Color(0x00000000),
    // blurSigma 为 0：不建 BackdropFilter，每帧省一次背景采样。
    blurSigma: 0,
  );
}

/// 把当前的 [GlassMode] 翻成 `LiquidGlassScope` 的 enabled + quality。
({bool enabled, bool ultra}) glassScopeFor(GlassMode mode) => switch (mode) {
  GlassMode.none => (enabled: false, ultra: false),
  GlassMode.standard => (enabled: true, ultra: false),
  GlassMode.ultra => (enabled: true, ultra: true),
};

/// 选中态滑块：一段透镜，全站共用。
///
/// 照 FlClash 底部 tab 的 `LiquidGlassStyle.lens`：不模糊、负折射向外凸、
/// 描边 0.42、带色散。它本身不填充，只靠边缘成形，所以给一层薄白让它在
/// 灰底上读得出来。
class GlassThumb extends StatelessWidget {
  const GlassThumb({super.key, this.radius, this.tintAlpha = 0.20});

  /// 缺省按 StadiumBorder（胶囊）。给圆角矩形时传对方的高度一半。
  final BorderRadius? radius;
  final double tintAlpha;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return LiquidGlass(
      style: LiquidGlassStyle(
        tint: Colors.white.withValues(alpha: tintAlpha),
        blur: 0,
        refraction: -4.3,
        bevel: 5.5,
        saturation: 1,
        brightness: dark ? 1.33 : 1,
        rim: dark ? 0.3 : 0.6,
        rimWidth: 1.1,
        endShade: 0.045,
        dispersion: 6.5,
        rimBlur: 1.5,
        hairline: 0.42,
      ),
      borderRadius: radius ?? BorderRadius.circular(999),
    );
  }
}
