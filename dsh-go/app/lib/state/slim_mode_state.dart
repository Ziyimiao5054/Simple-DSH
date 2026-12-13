// 精简模式原本用来把聊天之外的部分（桌宠、社区）收起来。两者都已删除，
// 现在只剩「工作」一种模式，这里保留最小状态，供抽屉与模式切换读取。

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app_mode_state.dart';

class SlimModeState {
  const SlimModeState({this.hidden = const {}, this.loaded = false});

  /// 旧版本存下的已收起项；现在没有可收起的项，恒为空。
  final Set<Object> hidden;
  final bool loaded;

  bool get on => false;

  /// 工作 always shows.
  bool showsMode(AppMode mode) => switch (mode) {
    AppMode.work => true,
  };

  List<AppMode> get modes => [
    for (final mode in AppMode.values)
      if (showsMode(mode)) mode,
  ];
}

class SlimModeController extends Notifier<SlimModeState> {
  @override
  SlimModeState build() => const SlimModeState(loaded: true);
}

final slimModeProvider = NotifierProvider<SlimModeController, SlimModeState>(SlimModeController.new);
