// 插件市场的排序方式。原来在市场统计里（那里还带着下载量/点赞的排序依据）；
// 市场统计删除后，这里只按"新"与原序排。

enum MarketSort { defaultOrder, trending, downloads, likes, newest }

/// 按 [sort] 稳定排序；没有统计时一律退化为按 [dateOf] 的新旧。
List<T> sortByEngagement<T>(
  List<T> items,
  MarketSort sort, {
  Object? Function(T item)? statsOf,
  DateTime? Function(T item)? dateOf,
  num Function(T item)? fallbackScoreOf,
}) {
  final indexed = [for (var i = 0; i < items.length; i++) (i, items[i])];
  int byDate((int, T) a, (int, T) b) {
    final da = dateOf?.call(a.$2);
    final db = dateOf?.call(b.$2);
    if (da != null && db != null) {
      final c = db.compareTo(da);
      if (c != 0) return c;
    }
    return a.$1.compareTo(b.$1);
  }

  switch (sort) {
    case MarketSort.newest:
    case MarketSort.trending:
    case MarketSort.downloads:
    case MarketSort.likes:
      indexed.sort(byDate);
    case MarketSort.defaultOrder:
      break;
  }
  return [for (final entry in indexed) entry.$2];
}
