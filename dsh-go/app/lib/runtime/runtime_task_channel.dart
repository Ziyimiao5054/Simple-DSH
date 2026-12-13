// 告诉原生「现在有没有任务在跑」。
//
// 没有任务时，引擎服务不占通知栏（DshService 闲置 30 秒后撤掉前台状态）；
// 有任务（聊天正在生成、手机操控在跑）时才挂回常驻通知，避免被系统回收。

import 'dart:async';

import 'package:flutter/services.dart';

/// 任务活动的心跳。失败不影响界面，只是服务少一次提示。
abstract final class RuntimeTaskChannel {
  static const _channel = MethodChannel('dsh/runtime');

  /// 最近一次报上去的值，重复的翻转不再过通道。
  static bool? _last;

  static void setActive(bool active) {
    if (_last == active) return;
    _last = active;
    unawaited(
      _channel.invokeMethod<void>('setTaskActive', {'active': active}).catchError((Object _) {
        // 通道不可用（Web、iOS）：下次再试。
        _last = null;
      }),
    );
  }
}
