// The capsule segmented control used across the app
// (settings, the model sheet, page tabs) in place of Material's
// SegmentedButton, whose equal flex segments wrap CJK labels one character
// per line on narrow phones or with large system text.

import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';

import '../../feel/feel.dart';
import '../theme/theme.dart';

/// One option of a [SegmentedPill].
class PillSegment<T> {
  const PillSegment(this.value, this.label);
  final T value;
  final String label;
}

/// 胶囊分段控件:一条胶囊底槽,选中项是一颗会滑动的胶囊。
///
/// ```
/// (( 跟随系统 )  浅色    深色  )
/// ```
///
/// - 各段**等宽**,滑块与底槽四周留同样的 [inset],两端同心;
/// - 文字永远一行,放不下时整体缩小,不会折成竖排;
/// - 点一段直接选中;按住左右拖,松手吸附到最近的一段;
/// - 滑块的运动照 FlClash 底部 tab 的透镜(`prism_ui/navigation_dock.dart`):
///   按下**放大** `min(25%, 16/最长边)` 再弹回,拖到第一段/最后一段还能
///   再拽出去一截(橡皮筋,上限 0.35 段)再弹回来,而且**落到新的一段之前
///   不落地**——手指松了也等滑块走完才收,这是 UIKit 的 hold-until-arrived;
/// - [expand] 为 false 时按最长的一段算宽度(给行内放置用,见
///   [SegmentedPill.naturalWidth])。
class SegmentedPill<T> extends StatefulWidget {
  const SegmentedPill({
    super.key,
    required this.segments,
    required this.selected,
    required this.onChanged,
    this.expand = true,
    this.height = 36,
    this.onReselect,
  }) : assert(segments.length >= 2);

  final List<PillSegment<T>> segments;
  final T selected;

  /// Null disables the control.
  final ValueChanged<T>? onChanged;

  /// A tap on the segment already selected (a 「自定义」 one opening its
  /// editor again); a drag that ends where it began is not one.
  final ValueChanged<T>? onReselect;

  /// Fill the available width (each segment an equal share); false sizes the
  /// control to its longest label.
  final bool expand;
  final double height;

  static const inset = 3.0;
  static const _labelPadding = 14.0;

  static TextStyle labelStyle(BuildContext context) =>
      Theme.of(context).textTheme.labelLarge!.copyWith(fontSize: 13.5, height: 1.2, letterSpacing: 0.1);

  /// The width of a non-expanded pill with [labels], at the current text size.
  static double naturalWidth(BuildContext context, List<String> labels) {
    final style = labelStyle(context).copyWith(fontWeight: FontWeight.w600); // the selected weight is widest
    final scaler = MediaQuery.textScalerOf(context);
    var widest = 0.0;
    for (final label in labels) {
      final painter = TextPainter(
        text: TextSpan(text: label, style: style),
        textScaler: scaler,
        maxLines: 1,
        textDirection: TextDirection.ltr,
      )..layout();
      if (painter.width > widest) widest = painter.width;
      painter.dispose();
    }
    return labels.length * (widest + 2 * _labelPadding) + 2 * inset;
  }

  @override
  State<SegmentedPill<T>> createState() => _SegmentedPillState<T>();
}

class _SegmentedPillState<T> extends State<SegmentedPill<T>> with TickerProviderStateMixin {
  /// 滑块位置,单位是"段"(0 = 第一段的中位,1.5 = 第二三段之间)。
  late final AnimationController _lens = AnimationController.unbounded(vsync: this);

  /// 抬起量 0..1:按下鼓起来,松手落回去。
  late final AnimationController _lift = AnimationController.unbounded(vsync: this);

  late final Listenable _motion = Listenable.merge([_lens, _lift]);

  /// 滑块要去的段位。松手后靠它判断"落定了没有",落定才让滑块落地。
  double _lensTarget = 0;

  /// 滑块此刻压在哪一段上:决定哪段文字变蓝加粗,也是拖动时触感的依据。
  late int _under;

  int? _pointer;
  Offset? _downAt;

  /// 手指已经横向划开,滑块开始跟手。只按不划的一律交给各段自己的点击。
  bool _dragging = false;

  /// 手指已经松开,但滑块还在路上:lift 等它落地再落。
  bool _dropping = false;

  // —— FlClash 底部 tab 的一组弹簧,navigation_dock.dart 原值 ——
  static final _pressSpring = SpringDescription.withDampingRatio(mass: 1, stiffness: 311, ratio: 0.593);
  static final _followSpring = SpringDescription.withDampingRatio(mass: 1, stiffness: 1024, ratio: 0.9);
  static final _liftSpring = SpringDescription.withDurationAndBounce(duration: const Duration(milliseconds: 250));
  static final _travelSpring = SpringDescription.withDurationAndBounce(
    duration: const Duration(milliseconds: 400),
    bounce: 0.15,
  );

  /// 抬到这么高之后松手才算"按到底了",否则等它抬满再落(UIKit 的规矩)。
  static const _liftSnap = 0.975;

  /// 滑块离目标这么近才算落地,落地才允许 lift 下落。
  static const _liftRelease = 0.04;

  /// 拖到两端之外还能再拽出去多少 dp。FlClash 用一个格子的 0.35,我们的
  /// 底槽只比滑块四周大 [SegmentedPill.inset],所以按像素给,别让它整个脱出去。
  static const _overdrag = 6.0;

  int get _index {
    final i = widget.segments.indexWhere((s) => s.value == widget.selected);
    return i < 0 ? 0 : i;
  }

  bool get _enabled => widget.onChanged != null;

  @override
  void initState() {
    super.initState();
    _under = _index;
    _lensTarget = _under.toDouble();
    _lens.value = _lensTarget;
    // lift 与滑块互相等:谁先到都会回头叫对方一次。
    _lens.addListener(_dropLift);
    _lift.addListener(_dropLift);
  }

  @override
  void didUpdateWidget(SegmentedPill<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    final index = _index;
    if (_pointer == null && _under != index) {
      _under = index;
      _lensTo(index.toDouble(), _travelSpring);
    }
  }

  @override
  void dispose() {
    _lens.dispose();
    _lift.dispose();
    super.dispose();
  }

  /// 橡皮筋:越拉越沉,渐近 [limit] 而永远到不了。
  static double _rubberBand(double overshoot, double limit) {
    final pull = 1 - 1 / (overshoot.abs() * 0.55 / limit + 1);
    return limit * pull * overshoot.sign;
  }

  void _springTo(AnimationController c, SpringDescription spring, double target) {
    if (AppMotion.reduced(context)) {
      c.value = target;
      return;
    }
    c.animateWith(
      SpringSimulation(
        spring,
        c.value,
        target,
        c.velocity,
        snapToEnd: true,
        tolerance: Tolerance(distance: 1e-3, velocity: 1e-3 * math.sqrt(spring.stiffness / spring.mass)),
      ),
    );
  }

  void _lensTo(double target, SpringDescription spring) {
    _lensTarget = target;
    _springTo(_lens, spring, target);
  }

  /// UIKit 的 hold-until-arrived:lift 抬满、滑块也落地之后才让它落回去。
  void _dropLift() {
    if (!_dropping || _pointer != null || _lift.value < _liftSnap) return;
    if ((_lensTarget - _lens.value).abs() > _liftRelease) return;
    _dropping = false;
    _springTo(_lift, _liftSpring, 0);
  }

  /// 手指横向位置 → 段位,两端外面走橡皮筋。
  double _positionAt(double x, double slot) {
    final position = (x - SegmentedPill.inset - slot / 2) / slot;
    final last = widget.segments.length - 1.0;
    final limit = _overdrag / slot;
    if (position < 0) return _rubberBand(position, limit);
    if (position > last) return last + _rubberBand(position - last, limit);
    return position;
  }

  /// 按下只鼓起来。滑块不动:这里可能在列表里,一次滑动不该让滑块跳一段,
  /// 真要拖它,[_follow] 划过触摸阈值之后才跟手。
  void _press(Offset local) {
    _downAt = local;
    _dragging = false;
    _dropping = false;
    _springTo(_lift, _liftSpring, 1);
  }

  /// 只记下压在哪个段上：两层文字现在字重相同，`_under` 不再影响画什么，
  /// 所以拖动途中一次 rebuild 都不用（原来每跨一段就 setState，整条胶囊连同两层
  /// 文字一起重建，跟手和帧率都是被这个拖垮的）。
  void _noteUnder(int index) => _under = index;

  void _follow(Offset local, double slot) {
    if (!_dragging) {
      final at = _downAt;
      if (at == null) return;
      final delta = local - at;
      // 横向只要过了 6dp 就跟手：等到系统触摸阈值（~18dp）才动，手感就是
      // 「先不动、然后突然跳过去」。竖着划才算滚动、才让给列表。
      if (delta.dx.abs() > 6 && delta.dx.abs() > delta.dy.abs()) {
        _dragging = true;
      } else if (delta.distance > (MediaQuery.maybeGestureSettingsOf(context)?.touchSlop ?? kTouchSlop)) {
        if (delta.dx.abs() <= delta.dy.abs()) _cancel();
        return;
      }
      if (!_dragging) return;
    }
    final position = _positionAt(local.dx, slot);
    _lensTo(position, _followSpring);
    final index = position.round().clamp(0, widget.segments.length - 1);
    if (index != _under) {
      // 流体档在划过每一段时就给一下触感;否则留到落定时给一下。
      if (AppMotion.fluid(context)) Feel.tick();
      _noteUnder(index);
    }
  }

  void _release(double slot) {
    _pointer = null;
    final at = _downAt;
    _downAt = null;
    final dragged = _dragging;
    _dragging = false;
    // 拖动选择已经移除（液态玻璃跟手逐帧重绘太卡），只按松手位置选一段。
    if (!dragged && at != null) {
      final index = _positionAt(at.dx, slot).round().clamp(0, widget.segments.length - 1);
      _under = index;
      _lensTo(index.toDouble(), _travelSpring);
      _pick(index, tick: true);
    } else if (dragged) {
      final index = _under;
      _lensTo(index.toDouble(), _travelSpring);
      _pick(index, tick: !AppMotion.fluid(context));
    }
    _dropping = true;
    _dropLift();
  }

  /// 让给了列表、或者被系统打断:不当成一次操作,滑块回原位。
  void _cancel() {
    _pointer = null;
    _downAt = null;
    _dragging = false;
    _dropping = false;
    final rest = _index;
    if (rest != _under) setState(() => _under = rest);
    _lensTo(rest.toDouble(), _travelSpring);
    _springTo(_lift, _pressSpring, 0);
  }

  void _pick(int index, {bool tick = true}) {
    final onChanged = widget.onChanged;
    if (onChanged == null) return;
    final value = widget.segments[index].value;
    if (value != widget.selected) {
      if (tick) Feel.tick();
      onChanged(value);
    }
  }

  void _tap(int index) {
    final value = widget.segments[index].value;
    if (value == widget.selected && widget.onReselect != null) return widget.onReselect!(value);
    _pick(index);
  }

  /// 一排标签。两层用同一份布局,只有颜色与字重不同,
  /// 这样裁出来的边界不会因为文本宽度变化而错位。
  Widget _labels({
    required TextStyle style,
    required Color colour,
    required FontWeight Function(int) weightFor,
    required bool enabled,
    required bool interactive,
  }) {
    final n = widget.segments.length;
    return Row(
      children: [
        for (var i = 0; i < n; i++)
          Expanded(
            child: Semantics(
              button: interactive,
              enabled: enabled,
              onTap: interactive && enabled ? () => _tap(i) : null,
              selected: interactive ? i == _index : null,
              inMutuallyExclusiveGroup: interactive,
              label: widget.segments[i].label,
              excludeSemantics: true,
              child: GestureDetector(
                behavior: interactive ? HitTestBehavior.opaque : HitTestBehavior.deferToChild,
                onTap: interactive && enabled ? () => _tap(i) : null,
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: DefaultTextStyle.merge(
                        style: style.copyWith(fontWeight: weightFor(i), color: colour),
                        child: Text(widget.segments[i].label, maxLines: 1, softWrap: false),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final enabled = _enabled;
    final n = widget.segments.length;
    final track = dark ? Colors.white.withValues(alpha: 0.07) : colors.onSurface.withValues(alpha: 0.06);
    final style = SegmentedPill.labelStyle(context);
    // Grows with large system text instead of squeezing the labels.
    final height = math.max(
      widget.height,
      MediaQuery.textScalerOf(context).scale(style.fontSize!) * style.height! + 2 * SegmentedPill.inset + 14,
    );
    final inner = height - 2 * SegmentedPill.inset;

    Widget pill(double width) {
      final slot = (width - 2 * SegmentedPill.inset) / n;
      // FlClash 的 growthOf:16dp,但不超过这一段的 25%。段越窄鼓得越少。
      final swell = math.min(0.25, 16 / math.max(math.max(slot, inner), 1));
      // 两层文字各建一次，滑块移动时只换裁剪框，不重建文字。
      final outerLabels = _labels(
        style: style,
        colour: colors.onSurfaceVariant,
        weightFor: (_) => FontWeight.w500,
        enabled: enabled,
        interactive: true,
      );
      final innerLabels = _labels(
        style: style,
        colour: colors.primary,
        weightFor: (_) => FontWeight.w500,
        enabled: enabled,
        interactive: false,
      );
      return Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: enabled
            ? (e) {
                _press(e.localPosition);
                _pointer = e.pointer;
              }
            : null,
        onPointerUp: enabled
            ? (e) {
                if (e.pointer != _pointer) return;
                _release(slot);
              }
            : null,
        onPointerCancel: enabled
            ? (e) {
                if (e.pointer != _pointer) return;
                _cancel();
              }
            : null,
        child: Opacity(
          opacity: enabled ? 1 : 0.5,
          child: Container(
            width: width,
            height: height,
            decoration: ShapeDecoration(color: track, shape: const StadiumBorder()),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                // 两层文字、同一份布局，各自裁到互不重叠的区域：
                //   滑块**外面**画次级色（evenOdd：整块减去滑块）；
                //   滑块**里面**画主色。
                // 旧写法把灰字整块画满、再把蓝字盖上去，字边缘的抗锯齿像素互相
                // 叠加 → 选中项看着发虚、像没抗锯齿。现在每个像素只画一次。
                Positioned.fill(
                  child: AnimatedBuilder(
                    animation: _motion,
                    // 文字画好就不再重建,只有滑块位置和裁剪框每帧动。
                    builder: (context, _) {
                      final scale = 1 + swell * _lift.value;
                      final left = SegmentedPill.inset + _lens.value * slot;
                      final band = slot * scale;
                      final bandLeft = left - (band - slot) / 2;
                      return Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Positioned.fill(
                            child: ClipPath(
                              clipper: _OutsideThumbClipper(left: bandLeft, width: band),
                              child: outerLabels,
                            ),
                          ),
                          Positioned(
                            left: left,
                            top: SegmentedPill.inset,
                            width: slot,
                            height: inner,
                            // 滑块本身：只描边 + 顶边高光，**不用 prism 的透镜**。
                            // 拖动时它每帧都在动，透镜每帧都要重新捕获背景、
                            // 换槽位，卡顿就是这么来的；FlClash 的 tab 滑块也是
                            // 画出来的路径，不是玻璃件。
                            child: Transform.scale(
                              scale: scale,
                              child: GlassSurface(
                                tier: GlassTier.pill,
                                stadium: true,
                                blur: false,
                                child: const SizedBox.expand(),
                              ),
                            ),
                          ),
                          // 滑块里的那份:主色,裁到滑块当前的位置与大小。
                          Positioned.fill(
                            child: ClipRect(
                              clipper: _ThumbClipper(left: bandLeft, width: band),
                              child: innerLabels,
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (!widget.expand) {
      return pill(SegmentedPill.naturalWidth(context, [for (final s in widget.segments) s.label]));
    }
    return LayoutBuilder(builder: (context, c) => pill(c.maxWidth));
  }
}

/// 按滑块当前的位置与大小裁出一段:滑块切过文字到哪里,主色就从哪里开始。
class _ThumbClipper extends CustomClipper<Rect> {
  _ThumbClipper({required this.left, required this.width});

  final double left;
  final double width;

  @override
  Rect getClip(Size size) => Rect.fromLTWH(left, 0, width, size.height);

  @override
  bool shouldReclip(_ThumbClipper old) => old.left != left || old.width != width;
}

/// 滑块的**外面**：整块减去滑块那一段（evenOdd）。外侧文字只画一次，
/// 不会和滑块里的主色字叠在一起。
class _OutsideThumbClipper extends CustomClipper<Path> {
  _OutsideThumbClipper({required this.left, required this.width});

  final double left;
  final double width;

  @override
  Path getClip(Size size) => Path()
    ..fillType = PathFillType.evenOdd
    ..addRect(Offset.zero & size)
    ..addRect(Rect.fromLTWH(left, 0, width, size.height));

  @override
  bool shouldReclip(_OutsideThumbClipper old) => old.left != left || old.width != width;
}
