// SPDX-FileCopyrightText: 2026 CikeSeven
// SPDX-License-Identifier: MIT

import 'package:flutter/material.dart';
import 'package:material_new_shapes/material_new_shapes.dart';

import 'accent.dart';
import 'surfaces.dart';

/// 首页（还没进对话）背景上那几片 Material 3 Expressive 形状。
///
/// 形状是 `material_new_shapes` 里的官方几何（Android 那 35 个），这里只描边、
/// 不填充：一条 1px 的线，颜色取当前配色的主色，透明度压得很低。摆法照 Pixel
/// 的欢迎页——一片大的九瓣曲奇压在顶部、一半在屏幕外，两段大半径的圆弧横过
/// 页面，右下一片小四叶。
///
/// 只在动态取色打开着时出现（`md3eBackdropProvider`），所以线色总是壁纸的色相。
class Md3eOrnament extends StatelessWidget {
  const Md3eOrnament({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = theme.extension<DshSurfaces>()?.accent ?? AppAccent.mist;
    return IgnorePointer(
      child: ExcludeSemantics(
        child: RepaintBoundary(
          child: CustomPaint(
            size: Size.infinite,
            painter: _OrnamentPainter(accent: accent, brightness: theme.brightness),
          ),
        ),
      ),
    );
  }
}

class _OrnamentPainter extends CustomPainter {
  _OrnamentPainter({required this.accent, required this.brightness});

  final AppAccent accent;
  final Brightness brightness;

  /// 线宽（逻辑像素）。形状只描边，所以细一点才安静。
  static const _hairline = 1.0;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    if (w <= 0 || h <= 0) return;
    final ink = accent.seedFor(brightness);
    Color line(double alpha) => ink.withValues(alpha: alpha);

    // 顶上一片大的九瓣曲奇：压过顶边，像 Pixel 那个花瓣。
    _shape(canvas, MaterialShapes.cookie9Sided, Offset(w * 0.44, -h * 0.04), w * 1.06, -0.14, line(0.22));
    // 右下的一小片四叶。
    _shape(canvas, MaterialShapes.clover4Leaf, Offset(w * 0.95, h * 0.60), w * 0.34, 0.32, line(0.14));
    // 两段弧：中间横过一道，左下再兜一道。
    _arc(canvas, Offset(w * 0.16, h * 0.34), w * 1.18, -0.46, 1.02, line(0.16));
    _arc(canvas, Offset(-w * 0.14, h * 1.08), w * 0.98, -0.92, 0.86, line(0.12));
  }

  /// 把归一化（0–1 方框）的形状描在 [center]，[side] 是框的边长，[turn] 是弧度。
  void _shape(Canvas canvas, RoundedPolygon shape, Offset center, double side, double turn, Color color) {
    final path = shape.toPath();
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(turn);
    canvas.translate(-side / 2, -side / 2);
    canvas.scale(side, side);
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = _hairline / side
        ..color = color,
    );
    canvas.restore();
  }

  void _arc(Canvas canvas, Offset center, double radius, double start, double sweep, Color color) {
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      start,
      sweep,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = _hairline
        ..color = color,
    );
  }

  @override
  bool shouldRepaint(_OrnamentPainter old) => old.accent != accent || old.brightness != brightness;
}
