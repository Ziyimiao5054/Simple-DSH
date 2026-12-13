import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/rendering.dart';

import '../../feel/feel.dart';
import '../theme/motion.dart';

/// Press feedback for anything tappable: settles to [AppMotion.pressScale]
/// (0.97) while held and back to 1 on release, never past it, on a spring that
/// turns around from wherever it is. In scrollable content the press waits
/// [AppMotion.press] before it shows, so a scroll doesn't flash what it passes
/// under the finger; once shown it stays that long, so a quick tap can be seen.
///
/// Two ways to use it:
///
/// - **Owns the tap**: pass [onTap] / [onLongPress]. Adds a light selection
///   haptic on tap and button semantics.
///   ```dart
///   Pressable(onTap: openCard, child: SuggestionCard(...))
///   ```
/// - **Feedback only**: leave both null and wrap a child that already handles
///   its own taps (an `InkWell`). It only listens to raw pointers, so it never
///   competes in the gesture arena; a pointer that moves past the touch slop (a
///   scroll) cancels the press. `GlassSurface(onTap:)` has one inside already.
///
/// Reduced motion keeps the scale at 1. The fluid tier ([AppMotion.fluid]) lets
/// the release pass 1 by a hair on its way back.
class Pressable extends StatefulWidget {
  const Pressable({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.scale = AppMotion.pressScale,
    this.growth = 0,
    this.haptic = true,
    this.enabled = true,
    this.semanticLabel,
    this.behavior = HitTestBehavior.deferToChild,
  });

  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  /// Scale while pressed. Read only when [growth] is 0.
  final double scale;

  /// FlClash 的弹性：按下时**放大**而不是缩小。
  ///
  /// 0 = 用 [scale] 缩小（旧行为，图片、卡片这类不该鼓的东西）；
  /// 1 = 按 FlClash 的公式鼓起来：`min(25%, 16 / 最长边)`，最多 16dp。
  /// 小按钮长得多、大按钮长得少，宽行只轻微一动。
  final double growth;

  /// Light selection click on tap (only when [onTap] is set).
  final bool haptic;

  /// False: no scale, no callbacks (the child still draws).
  final bool enabled;

  /// Read instead of the child's own text, when [Pressable] owns the tap.
  final String? semanticLabel;

  /// Which pointers count when it only gives feedback.
  final HitTestBehavior behavior;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> with TickerProviderStateMixin {
  // Unbounded: a fluid release passes the resting value.
  late final AnimationController _press = AnimationController.unbounded(vsync: this);

  /// 拖动拉扯的两个方向位移，独立弹簧，松手时各自回 0。
  late final AnimationController _pullX = AnimationController.unbounded(vsync: this);
  late final AnimationController _pullY = AnimationController.unbounded(vsync: this);

  /// 按下时的触点，拉扯量相对它算。
  Offset? _origin;

  Offset? _downAt;

  /// Running while a press in scrollable content waits to show.
  Timer? _delay;

  /// Running while a press that showed has to stay.
  Timer? _hold;

  /// 长按计时。裸 Listener 没有 GestureDetector 的识别器代劳。
  Timer? _longPress;
  int? _pointer;
  bool _longFired = false;
  bool _lifted = false;

  /// 手指已松、等抬起量涨满再落（ElasticPress 的 `_releasing`）。
  bool _releasing = false;

  /// 抬到这么高之后松手才算按到底，否则等它涨满再落：再快的点按也能看到
  /// 完整鼓一下（FlClash `navigation_dock.dart` 的 `_liftSnap`）。
  static const _liftSnap = 0.975;

  bool get _ownsTap => widget.onTap != null || widget.onLongPress != null;

  @override
  void initState() {
    super.initState();
    // 弹性档靠这个在抬起量涨满的瞬间才落下去。
    _press.addListener(_dropLiftIfReady);
  }

  @override
  void didUpdateWidget(Pressable oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Disabled mid-press: the release no longer reaches the gesture callbacks.
    if (oldWidget.enabled && !widget.enabled) _cancel();
  }

  @override
  void dispose() {
    _delay?.cancel();
    _hold?.cancel();
    _longPress?.cancel();
    _press.removeListener(_dropLiftIfReady);
    _press.dispose();
    _pullX.dispose();
    _pullY.dispose();
    super.dispose();
  }

  void _down([Offset? at]) {
    // 弹性档（按钮）不受「减少动画」影响：按下放大、拖动跟手是直接操作的反馈，
    // 不是装饰性动画，关掉系统动画后仍然要有，否则按钮像死的。
    if (!widget.enabled) return;
    if (widget.growth <= 0 && AppMotion.reduced(context)) return;
    _downAt = at;
    _origin = at;
    _lifted = false;
    _delay?.cancel();
    // 弹性档按下即鼓，不排队：实验室那颗（ElasticPress）本来就没有延迟，等 90ms
    // 只会让按钮"顿一下"。竖直拖动仍由 _move 里的取消逻辑让给列表。
    if (widget.growth > 0 || at == null || Scrollable.maybeOf(context) == null) {
      _show();
    } else {
      _delay = Timer(AppMotion.press, _show);
    }
  }

  void _show() {
    _delay = null;
    _hold?.cancel();
    if (widget.growth > 0) {
      // 弹性档没有 "hold 90ms" 这一步：落下去由 _dropLiftIfReady 判断。
      _releasing = false;
      _settle(1);
      return;
    }
    _hold = Timer(AppMotion.press, () {
      _hold = null;
      if (_lifted) _settle(0);
    });
    _settle(1);
  }

  /// 抬起量涨满了才让 lift 落下去（ElasticPress 的 `_settle`）。
  void _dropLiftIfReady() {
    if (!_releasing || _press.value < _liftSnap) return;
    _releasing = false;
    _settle(0);
  }

  /// The finger came up on a tap, which shows even if it was too quick to wait for.
  void _up() {
    _downAt = null;
    _origin = null;
    if (_delay case final delay?) {
      delay.cancel();
      _show();
    }
    _lifted = true;
    _releasePull();
    if (widget.growth > 0) {
      _releasing = true;
      _dropLiftIfReady();
      return;
    }
    if (_hold == null) _settle(0);
  }

  /// A scroll or the system took the pointer: no tap to show.
  void _cancel() {
    _downAt = null;
    _origin = null;
    _releasePull();
    _delay?.cancel();
    _delay = null;
    _hold?.cancel();
    _hold = null;
    // 让给了列表：不等涨满，立刻收回。
    _releasing = false;
    _settle(0);
  }

  /// FlClash 的按压弹簧（navigation_dock.dart 的 _pressSpring）。
  static final _growthSpring = SpringDescription.withDampingRatio(mass: 1, stiffness: 311, ratio: 0.593);

  /// 跟手弹簧：手指每动一下，拉扯量往目标值上追（navigation_dock.dart 的 _trackSpring）。
  static final _trackSpring = SpringDescription.withDurationAndBounce(duration: const Duration(milliseconds: 120));

  /// 拉扯上限：面板最短边的 7/32（navigation_dock.dart 的 _pullLimit）。
  static const _pullLimit = 7 / 32;

  /// 橡皮筋阻尼：越拉越沉，永远到不了 [limit]。
  static double _rubberBand(double overshoot, double limit) {
    if (limit <= 0) return 0;
    final pull = 1 - 1 / (overshoot.abs() * 0.55 / limit + 1);
    return limit * pull * overshoot.sign;
  }

  /// 把手指位移换成拉扯量，两个方向各走一次弹簧。
  void _pullToward(Offset position, Size panel) {
    final origin = _origin;
    if (origin == null || panel.isEmpty) return;
    final delta = position - origin;
    final limit = panel.shortestSide * _pullLimit;
    _pullX.animateWith(
      SpringSimulation(
        _trackSpring,
        _pullX.value,
        _rubberBand(delta.dx, limit),
        _pullX.velocity,
        snapToEnd: true,
        tolerance: const Tolerance(distance: 0.05, velocity: 0.5),
      ),
    );
    _pullY.animateWith(
      SpringSimulation(
        _trackSpring,
        _pullY.value,
        _rubberBand(delta.dy, limit),
        _pullY.velocity,
        snapToEnd: true,
        tolerance: const Tolerance(distance: 0.05, velocity: 0.5),
      ),
    );
  }

  void _releasePull() {
    _pullX.animateWith(
      SpringSimulation(
        _growthSpring,
        _pullX.value,
        0,
        _pullX.velocity,
        snapToEnd: true,
        tolerance: const Tolerance(distance: 0.02, velocity: 0.05),
      ),
    );
    _pullY.animateWith(
      SpringSimulation(
        _growthSpring,
        _pullY.value,
        0,
        _pullY.velocity,
        snapToEnd: true,
        tolerance: const Tolerance(distance: 0.02, velocity: 0.05),
      ),
    );
  }

  void _settle(double target) {
    if (widget.growth > 0) {
      _press.animateWith(
        SpringSimulation(
          _growthSpring,
          _press.value,
          target,
          _press.velocity,
          snapToEnd: true,
          tolerance: const Tolerance(distance: 0.002, velocity: 0.02),
        ),
      );
      return;
    }
    if (_press.value == target && !_press.isAnimating) return;
    if (target == 0 && AppMotion.fluid(context)) {
      _press.animateWith(
        SpringSimulation(
          AppMotion.releaseSpring,
          _press.value,
          0,
          _press.velocity,
          snapToEnd: true,
          tolerance: const Tolerance(distance: 0.002, velocity: 0.02),
        ),
      );
      return;
    }
    _press.animateWith(AppMotion.settle(AppMotion.pressSpring, _press.value, target, _press.velocity));
  }

  void _move(PointerMoveEvent event) {
    final at = _downAt;
    if (at == null) return;
    // 膨胀档：手指移动不是要取消按压，而是拽着按钮走（拉扯）。
    if (widget.growth > 0) {
      final box = context.findRenderObject();
      if (box is RenderBox) _pullToward(event.position, box.size);
      return;
    }
    // What the scrollable above goes by: on Android, well under kTouchSlop.
    final slop = MediaQuery.maybeGestureSettingsOf(context)?.touchSlop ?? kTouchSlop;
    if ((event.position - at).distance > slop) _cancel();
  }

  void _tap() {
    if (widget.haptic) Feel.tick();
    widget.onTap?.call();
  }

  @override
  Widget build(BuildContext context) {
    // The same tree whether enabled or not, so the child keeps its state.
    final Widget child;
    if (widget.growth > 0) {
      // FlClash 的 `_RenderPressTransform`：用**自己布局出来的尺寸**算放大与拉伸，
      // 不是父级给的约束。原来用 LayoutBuilder 的 maxWidth 当边长，行里一颗 44dp
      // 的按钮会被当成 800dp 算，放大比例被压到 2%，肉眼看不见。
      child = AnimatedBuilder(
        animation: Listenable.merge([_press, _pullX, _pullY]),
        child: widget.child,
        builder: (context, inner) => _PressTransform(
          lift: _press.value,
          pull: Offset(_pullX.value, _pullY.value),
          growth: widget.growth,
          child: inner!,
        ),
      );
    } else {
      child = ScaleTransition(
        scale: Tween(begin: 1.0, end: widget.scale).animate(_press),
        child: widget.child,
      );
    }
    if (!_ownsTap) {
      return Listener(
        behavior: widget.behavior,
        onPointerDown: (e) => _down(e.position),
        onPointerMove: _move,
        onPointerUp: (_) => _up(),
        onPointerCancel: (_) => _cancel(),
        child: child,
      );
    }
    // 自己处理点击：**弹性档（growth > 0）不走 GestureDetector**。
    //
    // tap 识别器一旦判定手指在拖动就吐 onTapCancel，按压当场被取消——按钮就再也
    // 做不出「跟着手指变形」的效果。FlClash 的 ElasticPress 也是裸 Listener：按下、
    // 移动、抬起自己判，拖动是拉扯而不是取消。不弹的档位保持原来的 GestureDetector，
    // 让手势竞技场去裁决（它可能和外面已有的 InkWell 共存）。
    final enabled = widget.enabled;
    if (widget.growth <= 0) {
      return Semantics(
        button: true,
        enabled: enabled,
        label: widget.semanticLabel,
        excludeSemantics: widget.semanticLabel != null,
        onTap: enabled && widget.onTap != null ? _tap : null,
        onLongPress: enabled ? widget.onLongPress : null,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          excludeFromSemantics: true,
          onTapDown: enabled ? (d) => _down() : null,
          onTapUp: enabled ? (_) => _up() : null,
          onTapCancel: enabled ? _cancel : null,
          onTap: enabled && widget.onTap != null ? _tap : null,
          onLongPress: enabled && widget.onLongPress != null
              ? () {
                  _up();
                  widget.onLongPress!();
                }
              : null,
          child: child,
        ),
      );
    }
    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.semanticLabel,
      // The label stands in for the visible text instead of repeating it.
      excludeSemantics: widget.semanticLabel != null,
      onTap: enabled && widget.onTap != null ? _tap : null,
      onLongPress: enabled ? widget.onLongPress : null,
      child: Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: enabled
            ? (e) {
                _pointer = e.pointer;
                _longFired = false;
                _down(e.position);
                if (widget.onLongPress != null) {
                  _longPress?.cancel();
                  _longPress = Timer(kLongPressTimeout, () {
                    if (_pointer != e.pointer || _downAt == null) return;
                    // 按住不动：算长按，抬手时不再触发 tap。
                    _longFired = true;
                    _up();
                    widget.onLongPress!();
                  });
                }
              }
            : null,
        onPointerMove: enabled
            ? (e) {
                if (e.pointer != _pointer) return;
                _move(e);
              }
            : null,
        onPointerUp: enabled
            ? (e) {
                if (e.pointer != _pointer) return;
                _pointer = null;
                _longPress?.cancel();
                _longPress = null;
                final tap = !_longFired && _withinSlop(e.position);
                _up();
                if (tap && widget.onTap != null) _tap();
              }
            : null,
        onPointerCancel: enabled
            ? (e) {
                if (e.pointer != _pointer) return;
                _pointer = null;
                _longPress?.cancel();
                _longPress = null;
                _cancel();
              }
            : null,
        child: child,
      ),
    );
  }

  /// 抬手时手指还在触摸阈值以内才算点了一下。
  bool _withinSlop(Offset position) {
    final at = _origin;
    if (at == null) return true;
    final slop = MediaQuery.maybeGestureSettingsOf(context)?.touchSlop ?? kTouchSlop;
    return (position - at).distance <= slop;
  }
}

/// FlClash `navigation_dock.dart` 的 `_PressTransform`：按下放大、拖拽拉伸并跟手。
///
/// 尺寸取自渲染对象**自己布局出来的 size**（不是父级约束），所以同一套参数在
/// 44dp 的圆钮和 300dp 的胶囊上都对。
class _PressTransform extends SingleChildRenderObjectWidget {
  const _PressTransform({required this.lift, required this.pull, required this.growth, required super.child});

  /// 0..1，按下抬起量。
  final double lift;

  /// 手指拉扯出的位移（dp）。
  final Offset pull;

  /// `Pressable.growth`，缩放的比例系数。
  final double growth;

  @override
  _RenderPressTransform createRenderObject(BuildContext context) =>
      _RenderPressTransform(lift: lift, pull: pull, growth: growth);

  @override
  void updateRenderObject(BuildContext context, _RenderPressTransform renderObject) {
    renderObject
      ..lift = lift
      ..pull = pull
      ..growth = growth;
  }
}

class _RenderPressTransform extends RenderProxyBox {
  _RenderPressTransform({required double lift, required Offset pull, required double growth})
    : _lift = lift,
      _pull = pull,
      _growth = growth;

  double _lift;
  Offset _pull;
  double _growth;

  set lift(double value) {
    if (value == _lift) return;
    _lift = value;
    markNeedsPaint();
  }

  set pull(Offset value) {
    if (value == _pull) return;
    _pull = value;
    markNeedsPaint();
  }

  set growth(double value) {
    if (value == _growth) return;
    _growth = value;
    markNeedsPaint();
  }

  /// `min(25%, 16 / 最长边)`：小件鼓得多，大件几乎不动。
  double get _amountOf => size.longestSide <= 0 ? 0 : math.min(0.25, 16 / size.longestSide) * _growth;

  Matrix4 get _transform {
    final swell = 1 + _amountOf * _lift;
    final scaleX = swell * (1 + _pull.dx.abs() / math.max(size.width, 1) * 0.5);
    final scaleY = swell * (1 + _pull.dy.abs() / math.max(size.height, 1) * 0.5);
    final center = size.center(Offset.zero);
    return Matrix4.diagonal3Values(scaleX, scaleY, 1)
      ..setTranslationRaw(center.dx * (1 - scaleX) + _pull.dx, center.dy * (1 - scaleY) + _pull.dy, 0);
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    if (child == null || size.isEmpty || (_lift == 0 && _pull == Offset.zero)) {
      layer = null;
      super.paint(context, offset);
      return;
    }
    layer = context.pushTransform(
      needsCompositing,
      offset,
      _transform,
      super.paint,
      oldLayer: layer is TransformLayer ? layer as TransformLayer? : null,
    );
  }
}
