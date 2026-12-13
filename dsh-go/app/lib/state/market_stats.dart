// 插件市场的下载量/点赞统计。原来的 1,312 行（拉取、缓存、投票身份、点赞
// 与表情）已删除；这里只留接口，所有数值恒为 0，界面上因此不显示统计行。

import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 一个条目的互动数字。
class ItemEngagementStats {
  const ItemEngagementStats({this.downloads = 0, this.likes = 0});

  final int downloads;
  final int likes;

  /// 没有数字时界面不画这一行。
  bool get hasCounts => downloads > 0 || likes > 0;

  static const empty = ItemEngagementStats();
}

/// 整份统计快照。
class MarketStatsSnapshot {
  const MarketStatsSnapshot();

  /// 某个条目的数字（没有统计）。
  ItemEngagementStats pluginStats(String? target) => ItemEngagementStats.empty;

  /// 这份快照什么时候生成（没有）。
  DateTime? get generatedAt => null;
}

/// 我点赞过什么。
class MarketEngagementState {
  const MarketEngagementState();

  bool isLiked(String? target) => false;

  /// 把统计解析成这个状态（没有统计时原样返回自己）。
  MarketEngagementState resolve(String? target, Object? base, {Object? snapshotGeneratedAt}) => this;
}

/// 一个插件在统计里的键；没有统计时为空。
String? pluginStatsTarget(String name) => null;

final marketStatsProvider = FutureProvider<MarketStatsSnapshot>(
  (ref) async => const MarketStatsSnapshot(),
);

final marketItemStatsProvider = Provider.family<ItemEngagementStats, String?>(
  (ref, target) => ItemEngagementStats.empty,
);

class MarketEngagementController extends Notifier<MarketEngagementState> {
  @override
  MarketEngagementState build() => const MarketEngagementState();

  /// 安装成功后上报（统计已删除：什么都不做）。
  Future<void> reportInstall(String? name) async {}
}

final marketEngagementProvider =
    NotifierProvider<MarketEngagementController, MarketEngagementState>(MarketEngagementController.new);
