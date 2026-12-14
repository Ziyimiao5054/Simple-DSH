// 外观：默认一套雾蓝配色（AppAccent.mist），另可选跟随系统壁纸的 Material You
// 动态取色（设置 › 主题 › 动态取色，Android 12 及以上）。
//
// 原来的六套预设、自定义取色与主题包已删除（2026-12-12）。壁纸取色按新做法
// 回到这里：原生 `DynamicColorPlugin`（android/.../theme/）给出 Monet 色调，
// 取它的主色交给 `AppAccent.derive` 推出整套配色（带对比度守卫），页面底色
// 见 `ui/theme/backdrop.dart`。浅色 / 深色 / 跟随系统仍在 `settings_state.dart`
// 的 `themeMode`。
//
// 等 UI 换了新的背景色，`themes/` 里剩余的调色板（palette / surfaces /
// semantic_colors）可以一并删掉。

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../themes/accent.dart';
import 'android_features.dart';
import 'settings_state.dart';

/// 系统壁纸的四个 Monet 色调（Android 12 起，`system_accent1_*` /
/// `system_neutral1_500` 的换算值）。
@immutable
class WallpaperPalette {
  const WallpaperPalette({required this.accent, required this.accentLight, required this.accentDark, required this.neutral});

  /// accent1-500：整个 App 的种子色。
  final Color accent;

  /// accent1-600：比 [accent] 暗一档。
  final Color accentLight;

  /// accent1-200：深色模式下的提亮版本。
  final Color accentDark;

  /// neutral1-500：页面中性的色相来源。
  final Color neutral;

  /// 解析 channel 的返回值；不是地图、或没有主色时为 `null`（不支持）。
  static WallpaperPalette? fromChannel(Object? raw) {
    if (raw is! Map) return null;
    Color? color(Object? value) => value is int ? Color(0xFF000000 | value) : null;
    final accent = color(raw['accent']);
    if (accent == null) return null;
    return WallpaperPalette(
      accent: accent,
      accentLight: color(raw['accentLight']) ?? accent,
      accentDark: color(raw['accentDark']) ?? accent,
      neutral: color(raw['neutral']) ?? accent,
    );
  }
}

/// `dsh/dynamic_color`，见 android/app/src/main/kotlin/.../theme/DynamicColorPlugin.kt。
class WallpaperPaletteChannel {
  const WallpaperPaletteChannel();

  static const channel = MethodChannel('dsh/dynamic_color');

  /// 这台设备没有壁纸色调时（Android 12 之前、副引擎、测试）为 `null`。
  Future<WallpaperPalette?> read() async {
    try {
      return WallpaperPalette.fromChannel(await channel.invokeMethod<Object?>('palette'));
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }
}

final wallpaperPaletteChannelProvider = Provider<WallpaperPaletteChannel>((ref) => const WallpaperPaletteChannel());

/// 系统壁纸色调；`null` 表示这台设备不支持或读失败。换壁纸后由 App 回前台
/// 时重读（`app.dart` 的 `didChangeAppLifecycleState`）。
final wallpaperPaletteProvider = FutureProvider<WallpaperPalette?>((ref) async {
  if (ref.watch(operatingSystemProvider) != 'android') return null;
  return ref.watch(wallpaperPaletteChannelProvider).read();
});

/// 当前配色：关着动态取色（默认）时是雾蓝；打开后由壁纸主色推出。
final accentProvider = Provider<AppAccent>((ref) {
  if (!ref.watch(settingsProvider.select((s) => s.dynamicColor))) return AppAccent.mist;
  final wallpaper = ref.watch(wallpaperPaletteProvider).value;
  if (wallpaper == null) return AppAccent.mist;
  return AppAccent.derive(wallpaper.accent, id: AppAccent.wallpaperId);
});

/// 首页背景那几片 MD3E 形状：动态取色打开着（配色来自壁纸）才有。
final md3eBackdropProvider = Provider<bool>((ref) => ref.watch(accentProvider).id == AppAccent.wallpaperId);

/// 写一次通知小图标的颜色（原生侧读它）。配色变了就重写。
final notifyAccentSyncProvider = Provider<void>((ref) {
  unawaited(_publish(ref.watch(accentProvider).seed.toARGB32()));
});

int? _published;

Future<void> _publish(int argb) async {
  if (_published == argb) return;
  _published = argb;
  try {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(notifyColorKey, argb);
  } catch (_) {
    // Tests: no preferences backend.
  }
}

/// 原生通知小图标着色的偏好键。
const notifyColorKey = 'appearance.notify_color';
