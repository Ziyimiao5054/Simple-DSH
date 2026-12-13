// 插件市场的互动组件（下载量行、点赞按钮、表情区、排序条）。
// 统计已删除：这些组件都画空，界面因此少一行。

import 'package:flutter/material.dart';

import '../../state/market_sort.dart';
import '../../state/market_stats.dart';

/// 排序条的选项与选中项：市场排序已无统计依据，界面不画。
class MarketSortBar extends StatelessWidget {
  const MarketSortBar({super.key, this.selected, this.onSelected});

  final MarketSort? selected;
  final ValueChanged<MarketSort>? onSelected;

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

/// 卡片底部的「下载 N · 赞 M」一行。
class EngagementInlineRow extends StatelessWidget {
  const EngagementInlineRow({
    super.key,
    this.downloads = 0,
    this.likes = 0,
    this.liked = false,
  });

  final int downloads;
  final int likes;
  final bool liked;

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

/// 详情页的点赞按钮。
class EngagementLikeButton extends StatelessWidget {
  const EngagementLikeButton({super.key, this.target, this.stats, this.compact = false});

  final String? target;
  final ItemEngagementStats? stats;
  final bool compact;

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

/// 详情页的表情（标签）区。
class EngagementReactionsSection extends StatelessWidget {
  const EngagementReactionsSection({
    super.key,
    this.target,
    this.stats,
    this.isWorkshop = false,
  });

  final String? target;
  final ItemEngagementStats? stats;
  final bool isWorkshop;

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

/// 「1.2k」这样的短数字：没有统计时返回空串。
String formatCompactCount(int count, {String? locale}) => count <= 0 ? '' : '$count';
