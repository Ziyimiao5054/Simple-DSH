// 按压实验室：把 FlClash 的「弹性拉伸 + 描边过渡」和 dsh 现有的按压放在一起对比。
//
// 左边是 dsh 现在的按钮（Pressable + GlassSurface），右边是 prism_ui 的
// （ElasticPress + PressSurface）。按住任一颗看手感、看描边有没有过渡。
//
// 只在这里用 prism_ui；确认效果后再决定要不要在全站铺开。

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:prism_ui/prism_ui.dart' show LiquidGlass, LiquidGlassHost, LiquidGlassStyle;
import 'package:prism_ui/navigation_dock.dart' show ElasticPress;
import 'package:prism_ui/press_surface.dart';

import '../../l10n/l10n.dart';
import '../../themes/surfaces.dart';
import '../common/pressable.dart';
import '../shell/page_frame.dart';
import '../theme/glass.dart';
import '../theme/app_icons.dart';
import '../theme/theme.dart';
import 'settings_widgets.dart';

class PressLabPage extends ConsumerWidget {
  const PressLabPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final colors = DshColors.of(context);
    final scheme = Theme.of(context).colorScheme;
    final surfaces = DshSurfaces.of(context);
    return LiquidGlassHost(
      enabled: true,
      child: AppPage.list(
      title: l10n.pressLabTitle,
      children: [
        _Section(
          title: l10n.pressLabDsh,
          note: l10n.pressLabDshNote,
          child: Wrap(
            spacing: 12,
            runSpacing: 12,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _dshCircle(context, surfaces, colors),
              _dshCapsule(context, surfaces, colors),
            ],
          ),
        ),
        _Section(
          title: l10n.pressLabFlClash,
          note: l10n.pressLabFlClashNote,
          child: Wrap(
            spacing: 12,
            runSpacing: 12,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _flCircle(context, scheme),
              _flCapsule(context, scheme),
            ],
          ),
        ),
        _Section(
          title: l10n.pressLabGlass,
          note: l10n.pressLabGlassNote,
          // 玻璃要压在内容上才看得出折射与高光：给它一条彩色带。
          child: Stack(
            alignment: Alignment.center,
            children: [
              const _ColorBand(),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  _glassCircle(context, scheme),
                  _glassCapsule(context, scheme),
                ],
              ),
            ],
          ),
        ),
        _Section(
          title: l10n.pressLabSizes,
          note: l10n.pressLabSizesNote,
          child: Wrap(
            spacing: 12,
            runSpacing: 12,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _flSized(context, scheme, 32),
              _flSized(context, scheme, 48),
              _flSized(context, scheme, 72),
              _flSized(context, scheme, 120),
            ],
          ),
        ),
        _Section(
          title: l10n.pressLabThumb,
          note: l10n.pressLabThumbNote,
          child: const _PillLab(),
        ),
      ],
      ),
    );
  }

  /// dsh 现在的圆形键：GlassSurface + Pressable。
  Widget _dshCircle(BuildContext context, DshSurfaces surfaces, DshColors colors) => Pressable(
    child: GlassSurface(
      tier: GlassTier.chrome,
      circle: true,
      padding: const EdgeInsets.all(14),
      child: Icon(AppIcons.menu, size: 22, color: Theme.of(context).colorScheme.onSurface),
    ),
  );

  Widget _dshCapsule(BuildContext context, DshSurfaces surfaces, DshColors colors) => Pressable(
    child: GlassSurface(
      tier: GlassTier.chrome,
      stadium: true,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      child: Text('新对话', style: Theme.of(context).textTheme.titleSmall),
    ),
  );

  /// FlClash 的圆形键：ElasticPress 在外，PressSurface 在内。
  Widget _flCircle(BuildContext context, ColorScheme scheme) => _elastic(
    PressSurface(
      fill: scheme.surfaceContainerLow,
      shape: const CircleBorder(),
      side: BorderSide(color: scheme.outlineVariant, width: 1),
      onPressed: () {},
      padding: const EdgeInsets.all(14),
      child: Icon(AppIcons.menu, size: 22, color: scheme.onSurface),
    ),
  );

  Widget _flCapsule(BuildContext context, ColorScheme scheme) => _elastic(
    PressSurface(
      fill: scheme.surfaceContainerLow,
      shape: const StadiumBorder(),
      side: BorderSide(color: scheme.outlineVariant, width: 1),
      onPressed: () {},
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      child: Text('新对话', style: Theme.of(context).textTheme.titleSmall),
    ),
  );

  Widget _flSized(BuildContext context, ColorScheme scheme, double side) => _elastic(
    PressSurface(
      fill: scheme.surfaceContainerLow,
      shape: const CircleBorder(),
      side: BorderSide(color: scheme.outlineVariant, width: 1),
      onPressed: () {},
      child: SizedBox.square(
        dimension: side,
        child: Center(child: Text('$side', style: Theme.of(context).textTheme.labelSmall)),
      ),
    ),
  );

  /// 玻璃 + 拉伸：ElasticPress 在外，LiquidGlass 在内。
  /// 玻璃没有 `fill`，它读的是背后被捕获的那层纹理。
  Widget _glassCircle(BuildContext context, ColorScheme scheme) => _elastic(
    LiquidGlass(
      style: _glassStyle(scheme),
      borderRadius: BorderRadius.circular(24),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Icon(AppIcons.menu, size: 22, color: scheme.onSurface),
      ),
    ),
  );

  Widget _glassCapsule(BuildContext context, ColorScheme scheme) => _elastic(
    LiquidGlass(
      style: _glassStyle(scheme),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        child: Text('新对话', style: Theme.of(context).textTheme.titleSmall),
      ),
    ),
  );

  /// 照 FlClash 的 `LiquidGlassStyle.regular` 浅色档抄的参数。
  /// prism_ui 有自己的 ColorScheme 类型，这里直接给构造函数，不走它的预设。
  LiquidGlassStyle _glassStyle(ColorScheme scheme) => LiquidGlassStyle(
    tint: (scheme.brightness == Brightness.dark ? scheme.surface : Colors.white)
        .withValues(alpha: scheme.brightness == Brightness.dark ? 0.62 : 0.54),
    contrast: scheme.brightness == Brightness.dark ? -0.4 : 0.4,
    saturation: scheme.brightness == Brightness.dark ? 2.84 : 2.08,
    rim: 0.28,
    rimWidth: 1.2,
    rimTail: 0.17,
    rimFocus: 1,
    rimAdded: 0.38,
    hairline: scheme.brightness == Brightness.dark ? 0 : 0.25,
    hairlineSide: 0.75,
  );

  /// FlClash 的拉伸：就是它自己的 [ElasticPress]，参数全用默认值
  /// （上限 16dp，随边长收窄，弹簧 311/0.593）。
  Widget _elastic(Widget child) => ElasticPress(child: child);
}

/// 滑块本身的手感：三段，按住看放大，拖到两端看橡皮筋，松手看它落到新的一段。
class _PillLab extends StatefulWidget {
  const _PillLab();

  @override
  State<_PillLab> createState() => _PillLabState();
}

class _PillLabState extends State<_PillLab> {
  GlassMode _mode = GlassMode.standard;

  @override
  Widget build(BuildContext context) => SegmentedPill<GlassMode>(
    segments: const [
      PillSegment(GlassMode.none, '关闭'),
      PillSegment(GlassMode.standard, '模糊'),
      PillSegment(GlassMode.ultra, '玻璃'),
    ],
    selected: _mode,
    onChanged: (mode) => setState(() => _mode = mode),
  );
}

/// 一条高对比的内容带：玻璃压在它上面才能看出折射、色散与边缘高光。
class _ColorBand extends StatelessWidget {
  const _ColorBand();

  static const _colors = [
    Color(0xFF2F6FED),
    Color(0xFFE85D3D),
    Color(0xFF1AA97B),
    Color(0xFFF2C230),
    Color(0xFF7B4DE0),
  ];

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(16),
    child: SizedBox(
      height: 120,
      child: Row(
        children: [
          for (final color in _colors) Expanded(child: ColoredBox(color: color)),
        ],
      ),
    ),
  );
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.note, required this.child});

  final String title;
  final String note;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return SettingsSection(
      title: title,
      footer: Text(note),
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
          child: child,
        ),
      ],
    );
  }
}
