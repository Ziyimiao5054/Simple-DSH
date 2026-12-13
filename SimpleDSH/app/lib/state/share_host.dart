// 官方站点的 host 常量。原来在 share_hosted/hosted_config.dart；托管分享
// 删除后，插件市场与安装回执仍需要一个"官方 host"来判断链接归属。

/// 官方站点。
const shareHostOrigin = 'https://go.chimneys.ai';

/// 视为同一个站点的 host（含镜像）。
const hostedOrigins = {shareHostOrigin, 'https://dsh.r2049.cn'};

/// 把 [url] 规整到官方 host；不是官方站点就原样返回。
String currentShareHostOrigin(String url) {
  final uri = Uri.tryParse(url);
  if (uri == null) return url;
  final origin = 'https://${uri.host.toLowerCase()}';
  if (!hostedOrigins.contains(origin)) return url;
  return '$shareHostOrigin${uri.path}${uri.hasQuery ? '?${uri.query}' : ''}';
}
