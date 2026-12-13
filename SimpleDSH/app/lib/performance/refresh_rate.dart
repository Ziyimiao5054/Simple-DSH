import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'performance_policy.dart';

/// Tells the platform that the app wants the screen's fastest refresh rate while
/// it is in the foreground.
///
/// 实测（Redmi K60 / 1440×3200）：交回偏好之后系统会落到 60Hz，手指一动再切回
/// 120Hz —— 那一段就是「跑不满」。所以前台一律要最高，退到后台由原生放手。
///
/// Some ROMs (HyperOS, OriginOS, ColorOS) cap third-party apps at 60 Hz unless the app
/// asks, and once it does they show the per-app refresh-rate switch as an in-app setting
/// — so the app has to offer the choice itself, including handing the decision back.
///
/// [RefreshRateMode.system] never declares anything: the ROM decides, and its own
/// touch boost decides when to reach 120.
class RefreshRateService {
  RefreshRateService._();

  static final RefreshRateService instance = RefreshRateService._();

  /// The channel MainActivity already serves for the app.
  @visibleForTesting
  static MethodChannel channel = const MethodChannel('dsh/app');

  /// The OS by Dart's name for it, so a test can be on another one.
  @visibleForTesting
  static String operatingSystem = Platform.operatingSystem;

  RefreshRateMode _mode = RefreshRateMode.max;
  bool _started = false;

  RefreshRateMode get mode => _mode;

  /// Sends the mode. Safe to call twice.
  void start() {
    if (_started || _systemDecides) return;
    _started = true;
    _sendMode();
    _sendActive();
  }

  /// iOS paces frames itself (ProMotion); nothing to ask for.
  static bool get _systemDecides => operatingSystem == 'ios';

  /// Called by the settings row and by the stored preference after launch.
  Future<void> setMode(RefreshRateMode mode) async {
    if (_mode == mode || _systemDecides) return;
    _mode = mode;
    _sendMode();
    _sendActive();
  }

  /// [RefreshRateMode.system] releases the preference instead.
  void _sendActive() => _send('setFrameActive', {'active': _mode != RefreshRateMode.system});

  void _sendMode() => _send('setRefreshRateMode', {'mode': _mode.name});

  void _send(String method, Map<String, Object?> arguments) {
    unawaited(channel.invokeMethod<void>(method, arguments).catchError((Object _) {}));
  }
}
