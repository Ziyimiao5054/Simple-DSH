import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../../state/app_info.dart';
import '../theme/theme.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// 应用标记：两份原始 SVG（`assets/brand/logo-outline.svg.txt` 与 `logo-filled.svg.txt`）。
///
/// - 浅色页面画镂空那份，深色页面画填充那份，由主题的明暗决定。
/// - [color]：整体罩一层单色（页脚、浏览器把手这类安静的位置）。
/// - [tile]：只为兼容旧调用点保留；两份 SVG 自带图标的圆角底色。
class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 28, this.color, this.tile = false});

  /// Side of the square mark (the SVGs are 81×81, so width = height).
  final double size;

  /// A flat tint over the whole mark (a quiet footer, the browser handle).
  final Color? color;

  /// Kept for call sites that used the launcher tile: the SVGs already carry
  /// the icon's rounded-square background, so it changes nothing now.
  final bool tile;

  /// Width / height of the mark.
  static const aspect = 1.0;

  /// The mark is a centred square: no optical shift.
  static final visualCentre = const Offset(0.5, 0.5);

  static Offset opticalShift(double size) => Offset.zero;

  /// The two originals: the outline on light pages, the filled one on dark.
  static String assetFor(Brightness brightness) => brightness == Brightness.dark
      ? 'assets/brand/logo-filled.svg.txt'
      : 'assets/brand/logo-outline.svg.txt';

  @override
  Widget build(BuildContext context) {
    final tint = color;
    return Semantics(
      label: AppInfo.wordmark,
      image: true,
      child: SizedBox.square(
        dimension: size,
        child: SvgPicture.asset(
          assetFor(Theme.of(context).brightness),
          fit: BoxFit.contain,
          colorFilter: tint == null ? null : ColorFilter.mode(tint, BlendMode.srcIn),
        ),
      ),
    );
  }
}

/// The glyph and a wordmark on one line.
///
/// Everything follows the word's size (0.95 × [height] by default, times the app's
/// text scale):
/// - the glyph is [glyphScale] × the word's size tall;
/// - its visual centre ([BrandMark.visualCentre]) sits on the centre of the word's
///   main band: the x-height for a lowercase word (「dsh-go」), the cap height for
///   capitals (「DSH」);
/// - [gapScale] × the word's size separates the glyph's ink from the word.
class BrandLockup extends StatelessWidget {
  const BrandLockup({
    super.key,
    this.height = 20,
    this.fontSize,
    this.label = AppInfo.wordmark,
    this.color,
    this.glyphColor,
    this.word,
  });

  /// The lockup's size; the word is set at 0.95 × this unless [fontSize] is given.
  final double height;

  /// The word's size, overriding the one derived from [height].
  final double? fontSize;

  final String label;

  /// The word's colour (default: onSurface).
  final Color? color;

  /// A flat glyph tint instead of the colour glyph.
  final Color? glyphColor;

  /// Drawn in place of [label] at the word's size (the drawer's online count);
  /// the glyph still centres on [label]'s band.
  final Widget? word;

  /// Glyph height / word size.
  static const glyphScale = 1.25;

  /// Gap between the glyph and the word / word size.
  static const gapScale = 0.36;

  /// x-height and cap height of the system sans, in ems (Roboto: 1082 and 1456 of
  /// 2048 units).
  static const xHeight = 0.528;
  static const capHeight = 0.711;

  /// Height above the baseline of the line the glyph centres on, for [label] set at
  /// [size].
  static double centreRise(String label, double size) =>
      (label.contains(RegExp('[a-z]')) ? xHeight : capHeight) * size / 2;

  /// Where the word starts, from the lockup's left edge, for a word drawn at [size]
  /// (after text scaling): glyph width + gap.
  static double wordInset(double size) => size * glyphScale * BrandMark.aspect + size * gapScale;

  double get _size => fontSize ?? height * 0.95;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    // The word's drawn size: the glyph and the gap scale with the text.
    final drawn = MediaQuery.textScalerOf(context).scale(_size);
    final glyph = drawn * glyphScale;
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        _GlyphBaseline(
          // A baseline this far below the glyph's top puts its visual centre on the
          // word's x-height (or cap-height) centre when the row aligns baselines.
          baseline: glyph * BrandMark.visualCentre.dy + centreRise(label, drawn),
          child: BrandMark(size: glyph, color: glyphColor),
        ),
        SizedBox(width: drawn * gapScale),
        word ??
            Text(
              label,
              style: AppType.wordmark(size: _size, color: color ?? scheme.onSurface),
            ),
      ],
    );
  }
}

/// Reports [baseline] as its child's alphabetic baseline.
class _GlyphBaseline extends SingleChildRenderObjectWidget {
  const _GlyphBaseline({required this.baseline, required super.child});

  final double baseline;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderGlyphBaseline(baseline);

  @override
  void updateRenderObject(BuildContext context, _RenderGlyphBaseline renderObject) {
    renderObject.baseline = baseline;
  }
}

class _RenderGlyphBaseline extends RenderProxyBox {
  _RenderGlyphBaseline(this._baseline);

  double _baseline;

  set baseline(double value) {
    if (value == _baseline) return;
    _baseline = value;
    markNeedsLayout();
  }

  @override
  double? computeDistanceToActualBaseline(TextBaseline baseline) => _baseline;

  @override
  double? computeDryBaseline(BoxConstraints constraints, TextBaseline baseline) => _baseline;
}
