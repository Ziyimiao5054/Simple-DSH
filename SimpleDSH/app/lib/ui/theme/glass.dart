import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:prism_ui/prism_ui.dart' as prism;

import '../common/pressable.dart';
import '../common/ui_trace.dart';

import 'motion.dart';
import 'shapes.dart';
import 'surfaces.dart';
import 'theme_style.dart';

/// 玻璃表面，按 FlClash 的做法画：**整棵树的背景每帧只捕获一次低分辨率纹理 →
/// 每块玻璃在自己的着色器里采样它（雾化 + 饱和度 + 描边 + 顶边高光）→ 外投影**。
///
/// ```dart
/// GlassSurface(
///   tier: GlassTier.chrome,
///   stadium: true,
///   onTap: openSessions,
///   padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
///   child: Text('修复登录重复提交'),
/// )
/// ```
///
/// ## 性能约定
///
/// 这里不用 `BackdropFilter`：那种写法每块玻璃各跑一遍高斯模糊，1440×3200 的
/// 屏上摆几张卡就跟不上 120Hz（实测）。pane 的捕获按玻璃覆盖的带状区域算，
/// N 块玻璃只付一次背景渲染。
///
/// - 玻璃 = prism 的 `LiquidGlass`：捕获一次、着色器采样，成本随玻璃面积走，
///   不随背景内容重绘走。
/// - `blur: false` 的调用点、`GlassMode.none`、高对比度模式都不建 pane，退回不透明
///   填充 + 描边（观感是磨砂纸，可读性不降）。
/// - `settled == 0`（弹层正在升起/被拖动）用不透明填充、不采样：动画里每帧重建
///   捕获纹理不划算。
///
/// ## 为什么阴影要单独画
///
/// 玻璃内部是半透明的,普通 `BoxShadow` 画在形状下方会透过玻璃、又被模糊
/// 一次,玻璃中间发灰。这里用 even-odd 裁剪,只在形状**外部**画投影。
class GlassSurface extends StatelessWidget {
  const GlassSurface({
    super.key,
    this.tier = GlassTier.card,
    this.borderRadius,
    this.circle = false,
    this.stadium = false,
    this.padding,
    this.blur,
    this.grouped = false,
    this.settled,
    this.style,
    this.onTap,
    this.onLongPress,
    this.child,
  }) : assert(!(circle && stadium), 'circle 与 stadium 只能二选一' /* l10n:keep developer-only assertion */);

  /// 材质层级,决定默认的填充 / 模糊 / 阴影 / 圆角。
  final GlassTier tier;

  /// 连续圆角半径。缺省按层级:chrome / sheet 用 xl(28)、card 用 md(14)、
  /// pill 用胶囊。
  final BorderRadiusGeometry? borderRadius;

  /// 圆形(顶栏圆钮、发送键底座)。
  final bool circle;

  /// 胶囊(半径永远等于高度一半)。
  final bool stadium;

  final EdgeInsetsGeometry? padding;

  /// 强制开 / 关模糊。null = 跟随层级默认值与主题总开关。
  final bool? blur;

  /// 与同一 `BackdropGroup` 下的其他玻璃共享一次背景采样。
  final bool grouped;

  /// 会动的玻璃(升起、被拖动的弹层)。0 = 在动:不采样背景,用不透明填充。
  /// 停稳后走向 1:模糊立刻开,藏在近乎不透明的填充后面,填充渐变回玻璃,所以
  /// 模糊出现时不跳。和 `blur: false` 不同,切换时模糊层留在树里,子树不重建。
  /// null = 一直是玻璃。
  final double? settled;

  /// 覆盖主题给的材质(极少用;例如审批卡要换警示色描边)。
  final GlassStyle? style;

  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final Widget? child;

  BorderRadiusGeometry get _radius =>
      borderRadius ??
      switch (tier) {
        GlassTier.chrome || GlassTier.sheet => AppShape.radiusXl,
        GlassTier.card => AppShape.radiusMd,
        GlassTier.pill => AppShape.radiusLg,
      };

  bool get _isStadium => stadium || (!circle && borderRadius == null && tier == GlassTier.pill);

  ShapeBorder _shapeFor(DshThemeStyle themeStyle, TextDirection? textDirection) {
    if (circle) return const CircleBorder();
    if (_isStadium) return const StadiumBorder();
    if (themeStyle.pack == null) return RoundedSuperellipseBorder(borderRadius: _radius);
    final resolved = _radius.resolve(textDirection);
    final scaled = borderRadius == null && tier == GlassTier.card
        ? BorderRadius.all(Radius.circular(themeStyle.cardRadius))
        : resolved;
    return themeStyle.shapeFor(scaled);
  }

  @override
  Widget build(BuildContext context) => _shell(context);

  Widget _shell(BuildContext context) {
    final surfaces = DshSurfaces.of(context);
    final themeStyle = DshThemeStyle.of(context);
    final s = style ?? surfaces.glass(tier);
    final highContrast = MediaQuery.maybeHighContrastOf(context) ?? false;
    // 走不透明填充那条路（不建 pane、不捕获背景）的四种情况：
    //   - 设置里关掉玻璃 / 系统高对比度 / 省电档；
    //   - 调用点传 `blur: false`（只要描边）；
    //   - **材质自己就是 `blurSigma == 0`**（抽屉面板、弹层里那些改用纯色填充的
    //     地方都这么写）。迁移到 pane 之后丢了这一条：整屏抽屉面板被当成一块
    //     玻璃去捕获背景，滑入时每帧重来一遍，列表还在里面滚——这就是掉到
    //     10fps 的原因。
    final wantBlur = blur ?? s.blurs;
    final reduce = !surfaces.blurEnabled || highContrast || uiTraceNoBlur || !wantBlur;
    if (uiTraceEnabled) {
      uiTrace('glass', 'build', {'tier': tier.name, 'blur': !reduce, 'grouped': grouped});
    }
    final textDirection = Directionality.maybeOf(context);
    final shape = _shapeFor(themeStyle, textDirection);
    final tappable = onTap != null || onLongPress != null;

    Widget content = child ?? const SizedBox.shrink();
    if (padding != null) content = Padding(padding: padding!, child: content);
    if (tappable) {
      content = Material(
        type: MaterialType.transparency,
        child: InkWell(
          customBorder: shape,
          onTap: onTap,
          onLongPress: onLongPress,
          child: Pressable(behavior: HitTestBehavior.translucent, child: content),
        ),
      );
    }

    // 玻璃关掉（设置里的「无」、高对比度、省电档、`blur: false`）：不建任何背景
    // 采样，只留一道描边，填充近乎不透明。按 FlClash 的扁平规矩：**不画顶边高光**
    // （那边的列表行、搜索框都只有一块面），也不投影。
    if (reduce) {
      return CustomPaint(
        foregroundPainter: _GlassEdgePainter(
          shape: shape,
          hairline: surfaces.rimEnabled ? s.hairline : Colors.transparent,
          hairlineWidth: s.hairlineWidth,
          rim: Colors.transparent,
          textDirection: textDirection,
        ),
        child: DecoratedBox(
          decoration: ShapeDecoration(shape: shape, color: s.fallbackFill),
          child: content,
        ),
      );
    }

    // 玻璃：交给 prism 的 pane（FlClash 的做法）。整棵树的背景每帧只捕获一次，
    // 每块玻璃在自己的着色器里采样那张纹理 —— 不再是每块玻璃各跑一遍高斯模糊。
    // `settled == 0`（弹层在动）时用不透明填充、不采样，避免动画里每帧重建纹理。
    return prism.LiquidGlass(
      style: _liquidStyle(context, s, surfaces, solid: settled == 0),
      borderRadius: _borderRadiusOf(shape, textDirection),
      shadows: s.shadows,
      child: content,
    );
  }

  /// 把 dsh 的材质参数翻成 prism 的着色器参数。
  ///
  /// 不走真模糊（`blur`），用 FlClash 按钮那套雾化（`haze`）：读的是低分辨率捕获
  /// 纹理，一个像素几个采样，比 `ImageFilter.blur` 便宜得多。面板类不做出透镜
  /// 效果，把折射/斜面孔径归零。
  ///
  /// 边高与发丝线**跟着材质走**：`GlassStyle.hairline` / `rim` 是透明的就一根都不画
  /// （设置页的分组卡片、行都是这样——FlClash 的列表是一块纯面，没有描边），
  /// 只有材质真的要描边时才给它 FlClash 的强度：小件（顶栏、按钮、胶囊）用
  /// `pill` 的 0.35，大件（卡片、弹层）用 `regular` 的 0.25。
  prism.LiquidGlassStyle _liquidStyle(BuildContext context, GlassStyle s, DshSurfaces surfaces, {required bool solid}) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final edge = surfaces.rimEnabled;
    final small = tier == GlassTier.chrome || tier == GlassTier.pill;
    final hairline = edge && s.hairline.a > 0 ? (small ? 0.35 : 0.25) : 0.0;
    final rim = edge && s.rim.a > 0 ? 0.28 : 0.0;
    if (solid) {
      return prism.LiquidGlassStyle(
        tint: s.fallbackFill,
        blur: 0,
        haze: 0,
        saturation: 1,
        refraction: 0,
        bevel: 0,
        rim: 0,
        hairline: 0,
      );
    }
    return prism.LiquidGlassStyle(
      tint: s.fill,
      contrast: dark ? -0.4 : 0.4,
      blur: 0,
      haze: 0.72,
      hazeBlur: 15.6,
      saturation: s.saturation,
      refraction: 0,
      bevel: 0,
      rim: rim,
      rimWidth: 1.2,
      hairline: hairline,
      hairlineSide: 0.75,
    );
  }

  BorderRadius _borderRadiusOf(ShapeBorder shape, TextDirection? textDirection) {
    if (circle || _isStadium) return const BorderRadius.all(Radius.circular(999));
    if (shape is RoundedSuperellipseBorder) return shape.borderRadius.resolve(textDirection);
    if (shape is RoundedRectangleBorder) return shape.borderRadius.resolve(textDirection);
    return _radius.resolve(textDirection);
  }
}

final _glassPaths = <(ShapeBorder, Rect, TextDirection?), Path>{};
const _glassPathCacheLimit = 64;

Path _cachedOuterPath(ShapeBorder shape, Rect rect, TextDirection? textDirection) {
  final key = (shape, rect, textDirection);
  final cached = _glassPaths.remove(key);
  if (cached != null) {
    _glassPaths[key] = cached;
    return cached;
  }
  final path = shape.getOuterPath(rect, textDirection: textDirection);
  if (_glassPaths.length >= _glassPathCacheLimit) _glassPaths.remove(_glassPaths.keys.first);
  _glassPaths[key] = path;
  return path;
}

/// 发丝描边 + 顶边高光。描边画在形状内侧,裁剪时不会被切掉一半。
class _GlassEdgePainter extends CustomPainter {
  _GlassEdgePainter({
    required this.shape,
    required this.hairline,
    required this.hairlineWidth,
    required this.rim,
    required this.textDirection,
  });

  final ShapeBorder shape;
  final Color hairline;
  final double hairlineWidth;
  final Color rim;
  final TextDirection? textDirection;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final rect = Offset.zero & size;
    final width = math.max(hairlineWidth, 0.5);
    final path = _cachedOuterPath(shape, rect.deflate(width / 2), textDirection);
    if (hairline.a > 0) {
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = width
          ..color = hairline,
      );
    }
    if (rim.a > 0) {
      final highlight = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(width, 0.8)
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [rim, rim.withValues(alpha: 0)],
          stops: const [0, 0.45],
        ).createShader(rect);
      canvas.drawPath(path, highlight);
    }
  }

  @override
  bool shouldRepaint(_GlassEdgePainter old) =>
      old.shape != shape ||
      old.hairline != hairline ||
      old.hairlineWidth != hairlineWidth ||
      old.rim != rim ||
      old.textDirection != textDirection;
}

/// The glass of a panel that slides in and out on [motion] (0..1): an opaque fill while it
/// moves, since a moving blur re-samples what is behind it every frame, and glass at rest.
/// Once it stops, the opaque fill clears into glass over [AppMotion.glassIn]. Moving uses
/// the opaque fill immediately so disabling the blur cannot expose sharp background text.
/// The blur stays in the tree throughout, so the panel's content is not rebuilt either.
class SlidingGlass extends StatefulWidget {
  const SlidingGlass({
    super.key,
    required this.motion,
    required this.tier,
    required this.borderRadius,
    this.held,
    this.style,
    this.child,
  });

  final Animation<double> motion;

  /// Optional drag offset off rest (e.g. a sheet held under a finger): non-zero
  /// keeps the surface unsampled behind its opaque fill.
  final Animation<double>? held;
  final GlassTier tier;

  /// 覆盖 [tier] 的样式。整屏面板用它关掉模糊，免得每帧铺满一次采样。
  final GlassStyle? style;
  final BorderRadiusGeometry borderRadius;
  final Widget? child;

  @override
  State<SlidingGlass> createState() => _SlidingGlassState();
}

class _SlidingGlassState extends State<SlidingGlass> with SingleTickerProviderStateMixin {
  late final AnimationController _settled = AnimationController(
    vsync: this,
    duration: AppMotion.glassIn,
    value: _atRest ? 1 : 0,
  );

  bool get _atRest =>
      widget.motion.value == 1 && widget.motion.status != AnimationStatus.reverse && (widget.held?.value ?? 0) == 0;

  bool _instant(BuildContext context) =>
      AppMotion.reduced(context) ||
      !DshSurfaces.of(context).blurEnabled ||
      (MediaQuery.maybeHighContrastOf(context) ?? false) ||
      uiTraceNoBlur;

  @override
  void initState() {
    super.initState();
    widget.motion.addListener(_sync);
    widget.motion.addStatusListener(_onStatus);
    widget.held?.addListener(_sync);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(SlidingGlass old) {
    super.didUpdateWidget(old);
    final motionChanged = !identical(old.motion, widget.motion);
    final heldChanged = !identical(old.held, widget.held);
    if (motionChanged) {
      old.motion.removeListener(_sync);
      old.motion.removeStatusListener(_onStatus);
      widget.motion.addListener(_sync);
      widget.motion.addStatusListener(_onStatus);
    }
    if (heldChanged) {
      old.held?.removeListener(_sync);
      widget.held?.addListener(_sync);
    }
    if (motionChanged || heldChanged) _sync();
  }

  @override
  void dispose() {
    widget.motion.removeListener(_sync);
    widget.motion.removeStatusListener(_onStatus);
    widget.held?.removeListener(_sync);
    _settled.dispose();
    super.dispose();
  }

  void _onStatus(AnimationStatus _) => _sync();

  void _sync() {
    final value = widget.motion.value;
    final atRest = _atRest;
    if (value == 0) {
      // Out of sight: nothing to fade, and no reason to keep sampling.
      if (_settled.value != 0) _settled.value = 0;
    } else if (_instant(context)) {
      final target = atRest ? 1.0 : 0.0;
      if (_settled.value != target || _settled.isAnimating) _settled.value = target;
    } else if (atRest) {
      if (!_settled.isForwardOrCompleted) _settled.forward();
    } else if (_settled.isForwardOrCompleted || _settled.value != 0) {
      _settled.value = 0;
    }
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _settled,
    builder: (context, child) => GlassSurface(
      tier: widget.tier,
      style: widget.style,
      borderRadius: widget.borderRadius,
      settled: _settled.value,
      child: child,
    ),
    child: widget.child,
  );
}

/// [child]'s glass without its blur, for chrome floating over a web page: the page is a
/// native view, which a backdrop filter can't see. It would blur whatever Flutter drew
/// underneath instead, and show it through the key as a band.
class GlassOverNativeView extends StatelessWidget {
  const GlassOverNativeView({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final surfaces = DshSurfaces.of(context);
    if (!surfaces.blurEnabled) return child;
    return Theme(
      data: theme.copyWith(
        extensions: [
          for (final e in theme.extensions.values)
            if (e is! DshSurfaces) e,
          surfaces.copyWith(glassMode: GlassMode.none),
        ],
      ),
      child: child,
    );
  }
}
