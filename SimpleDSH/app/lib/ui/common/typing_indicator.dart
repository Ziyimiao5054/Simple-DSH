import 'package:flutter/material.dart';

/// 等待首个 token 时的指示：三个静止的小点。
class TypingIndicator extends StatelessWidget {
  const TypingIndicator({super.key, this.color, this.state});

  /// 点用的颜色；默认跟主题色。
  final Color? color;

  /// 旧参数（光球演哪一段）：已无作用。
  final Object? state;

  @override
  Widget build(BuildContext context) {
    final ink = color ?? Theme.of(context).colorScheme.primary;
    return SizedBox(
      height: 20,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < 3; i++)
            Padding(
              padding: EdgeInsets.only(right: i == 2 ? 0 : 4),
              child: SizedBox.square(dimension: 4, child: DecoratedBox(decoration: BoxDecoration(color: ink, shape: BoxShape.circle))),
            ),
        ],
      ),
    );
  }
}
