// 抽屉顶部：只有品牌锁定（标记 + 字标）。原来这里显示「连续来了 N 天」并可
// 打开「来过的日子」，那个页面已删除。

import 'package:flutter/material.dart';

import 'brand_mark.dart';

class DrawerTopLine extends StatelessWidget {
  const DrawerTopLine({super.key, this.height = 19});

  /// As [BrandLockup.height].
  final double height;

  @override
  Widget build(BuildContext context) => BrandLockup(height: height);
}
