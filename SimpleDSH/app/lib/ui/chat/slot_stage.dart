// 整页的透传容器，与 slot 无关时原样返回子节点。
import 'package:flutter/widgets.dart';

class SlotStage extends StatelessWidget {
  const SlotStage({super.key, this.sessionId, this.aside = false, required this.child});

  final String? sessionId;
  final bool aside;
  final Widget child;

  @override
  Widget build(BuildContext context) => child;
}
