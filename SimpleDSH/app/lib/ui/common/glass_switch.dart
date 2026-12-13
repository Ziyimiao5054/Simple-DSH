// dsh 的开关：直接用 FlClash 的那一枚（prism_ui 的 Switch），不另写一套。
//
// 它的拇指平时在轨道里，按下时抬出轨道外；开着玻璃效果时，抬起来的那枚
// 拇指变成一片透镜，折射轨道和背后的内容——就是 FlClash 里"自动检查更新"
// 那种开关的样子。拖动、点击、无障碍语义都由它自己处理。

import 'package:flutter/material.dart';
import 'package:prism_ui/prism_ui.dart' as prism;

import '../../feel/feel.dart';
import 'prism_scope.dart';

class GlassSwitch extends StatelessWidget {
  const GlassSwitch({
    super.key,
    required this.value,
    required this.onChanged,
    this.semanticLabel,
  });

  final bool value;

  /// Null 变灰、不可点。
  final ValueChanged<bool>? onChanged;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final onChanged = this.onChanged;
    return PrismScope(
      child: prism.Switch(
        value: value,
        semanticLabel: semanticLabel,
        onChanged: onChanged == null
            ? null
            : (next) {
                Feel.toggle(next);
                onChanged(next);
              },
      ),
    );
  }
}
