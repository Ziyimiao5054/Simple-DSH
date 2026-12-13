// 设置里的"选一个":行尾是当前值 + 一个上下箭头，点开是从值上展开的菜单
// （prism_ui 的 PopupAnchor + PopupMenu —— FlClash 那一套展开动画与玻璃菜单）。
//
// 拆成两块：
// - [OptionsPopover] 只是行尾那颗值（值文字 + 箭头 + 菜单），行要不要整行可点由
//   调用方决定；
// - [SettingsOptionsTile] 是完整的设置行（图标 + 标题 + 副标题 + 那颗值）。
//
// 语言、刷新率、玻璃效果、字号、启动模式、Linux 代理、引擎参数里的枚举项都走它。

import 'package:flutter/material.dart';
import 'package:prism_ui/prism_ui.dart' as prism;

import '../common/prism_scope.dart';
import 'index/spots.dart';
import 'settings_widgets.dart' show SettingsTile;

/// 菜单的开关权柄：行本身点一下也要能开，而 [prism.PopupAnchor] 的 `open` 只在
/// 它的 targetBuilder 里给得出来，所以先造一个盒子，值和行都往里放。
class PopupHandle {
  void Function()? show;

  void call() => show?.call();
}

/// 把任意「看起来像个控件」的 [child] 变成菜单的锚点：点它就从它身上展开
/// [items]。新建对话那排「模式 / 权限」用的是它 —— 那些不是设置行，没法套
/// [OptionsPopover]，但要的是同一份展开动画与玻璃菜单。
class GlassMenu extends StatelessWidget {
  const GlassMenu({super.key, required this.child, required this.items, this.maxVisibleItems});

  /// 目标本身。它自己的点击由这里接管（会调 `open`），不要另外传 onTap。
  final Widget Function(VoidCallback open) child;

  final List<prism.PopupMenuItem> Function() items;

  /// 超过这么多项才滚动，半行露出下一项。
  final int? maxVisibleItems;

  @override
  Widget build(BuildContext context) {
    return PrismScope(
      child: prism.PopupAnchor(
        targetBuilder: (open) => prism.PressRegion(onTap: open, child: child(open)),
        popupBuilder: (_) => prism.PopupMenu(maxVisibleItems: maxVisibleItems, items: items()),
      ),
    );
  }
}

/// 行尾那颗值：当前值 + 上下箭头，点开是从值上展开的菜单。
class OptionsPopover<T> extends StatelessWidget {
  const OptionsPopover({
    super.key,
    required this.options,
    required this.selected,
    required this.labelOf,
    required this.onChanged,
    this.handle,
    this.maxVisibleItems,
  });

  final List<T> options;
  final T selected;
  final String Function(T value) labelOf;

  /// Null 时值变灰、菜单开不出来。
  final ValueChanged<T>? onChanged;

  /// 行想把「点整行也开菜单」接上时传进来。
  final PopupHandle? handle;

  /// 超过这么多项才滚动，半行露出下一项。
  final int? maxVisibleItems;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final onChanged = this.onChanged;
    return PrismScope(
      child: prism.PopupAnchor(
        targetBuilder: (open) {
          handle?.show = open;
          return _ValueTarget(
            label: labelOf(selected),
            style: theme.textTheme.bodyMedium!.copyWith(
              color: onChanged == null
                  ? theme.colorScheme.onSurface.withValues(alpha: 0.38)
                  : theme.colorScheme.onSurfaceVariant,
            ),
            onPressed: onChanged == null ? null : open,
          );
        },
        popupBuilder: (_) => prism.PopupMenu(
          maxVisibleItems: maxVisibleItems,
          items: [
            for (final option in options)
              prism.PopupMenuItem(
                label: labelOf(option),
                checked: option == selected,
                onPressed: onChanged == null ? null : () => onChanged(option),
              ),
          ],
        ),
      ),
    );
  }
}

/// 行尾是当前值、点开是一份菜单的设置行。
class SettingsOptionsTile<T> extends StatelessWidget {
  const SettingsOptionsTile({
    super.key,
    this.icon,
    this.title,
    this.spot,
    this.subtitle,
    required this.options,
    required this.selected,
    required this.labelOf,
    required this.onChanged,
    this.maxVisibleItems,
  }) : assert(title != null || spot != null);

  final IconData? icon;

  /// Defaults to [spot]'s title.
  final String? title;
  final SettingSpot? spot;
  final String? subtitle;

  final List<T> options;
  final T selected;
  final String Function(T value) labelOf;
  final ValueChanged<T>? onChanged;
  final int? maxVisibleItems;

  @override
  Widget build(BuildContext context) {
    final handle = PopupHandle();
    return SettingsTile(
      icon: icon,
      title: title,
      spot: spot,
      subtitle: subtitle,
      chevron: false,
      onTap: onChanged == null ? null : handle.call,
      trailing: OptionsPopover<T>(
        options: options,
        selected: selected,
        labelOf: labelOf,
        onChanged: onChanged,
        handle: handle,
        maxVisibleItems: maxVisibleItems,
      ),
    );
  }
}

/// 行尾那颗值本身：值 + 箭头。按下交给 [prism.PressRegion] —— 光标、无障碍、
/// 按下去就展开菜单都由它管。
class _ValueTarget extends StatelessWidget {
  const _ValueTarget({required this.label, required this.style, required this.onPressed});

  static const _maxWidth = 160.0;

  final String label;
  final TextStyle style;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return prism.PressRegion(
      onTap: onPressed,
      child: DefaultTextStyle.merge(
        style: style,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 3,
            children: [
              Flexible(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: _maxWidth),
                  child: prism.PopupValueText(label, alignment: AlignmentDirectional.centerEnd),
                ),
              ),
              Icon(Icons.unfold_more, size: 15, color: style.color),
            ],
          ),
        ),
      ),
    );
  }
}
