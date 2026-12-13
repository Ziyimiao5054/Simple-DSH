// 聊天页的「栖木 / 遮挡 / 让位」
// 三类装饰器只做透传：没有宠物时它们不改变布局。
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// 宠物能站的位置：输入框、运行条、底栏、横幅、插件条。
/// 桩保留枚举，调用点的 `SlotKind.x` 不再影响布局。
enum SlotKind { composer, strip, dock, banner, plugin }

/// 让浮起的东西站上去的那层；没有时直接返回 [child]。
class SlotPerch extends StatelessWidget {
  const SlotPerch({super.key, required this.kind, this.active = true, required this.child});

  final SlotKind kind;
  final bool active;
  final Widget child;

  @override
  Widget build(BuildContext context) => child;
}

/// 遮挡区域；没有时直接返回 [child]。
class SlotCover extends StatelessWidget {
  const SlotCover({super.key, required this.active, required this.child});

  final bool active;
  final Widget child;

  @override
  Widget build(BuildContext context) => child;
}

/// 让位区域；没有时直接返回 [child]。
class SlotAvoid extends StatelessWidget {
  const SlotAvoid({super.key, required this.active, required this.child});

  final bool active;
  final Widget child;

  @override
  Widget build(BuildContext context) => child;
}

/// 舞台作用域（谁站在哪儿）；没有时永远为空。
class SlotScope extends InheritedWidget {
  const SlotScope({super.key, required this.occupied, required super.child});

  final ValueListenable<SlotKind?> occupied;

  static SlotScope? maybeOf(BuildContext context) => context.dependOnInheritedWidgetOfExactType<SlotScope>();

  @override
  bool updateShouldNotify(SlotScope oldWidget) => occupied != oldWidget.occupied;
}
