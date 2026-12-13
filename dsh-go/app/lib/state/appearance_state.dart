// 外观：只剩一套默认配色（AppAccent.mist）。
//
// 原来的六套预设、自定义取色、壁纸取色、主题包与临时预览都已删除
// （2026-12-12）。浅色 / 深色 / 跟随系统仍在 `settings_state.dart` 的
// `themeMode`，界面在 `ui/settings/appearance/appearance_page.dart`。
//
// 等 UI 换了新的背景色，`themes/` 里剩余的调色板（palette / surfaces /
// semantic_colors）可以一并删掉，届时这个文件也只是 `AppAccent.mist` 的来源。

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../themes/accent.dart';

/// 当前配色：固定默认。
final accentProvider = Provider<AppAccent>((ref) => AppAccent.mist);

/// 写一次通知小图标的颜色（原生侧读它）。
///
/// 配色固定后只会写一次；保留是为了让已装的用户在升级后把通知图标
/// 从旧颜色改回来。
final notifyAccentSyncProvider = Provider<void>((ref) {
  unawaited(_publish(AppAccent.mist.seed.toARGB32()));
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
