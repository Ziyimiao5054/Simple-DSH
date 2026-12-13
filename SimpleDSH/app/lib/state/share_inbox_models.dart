// 「别的 App 分享进来的内容」的模型。原在 links/share_intake.dart；分享模块
// 删除后，compose_inbox（把外部内容填进新对话草稿）仍需要这几个类型。

/// 分享进来的一个文件（已复制到应用缓存）。
class ShareFile {
  const ShareFile({required this.name, required this.path});

  final String name;
  final String path;
}

/// 一份分享进来的内容。
class IncomingShare {
  const IncomingShare({
    this.files = const [],
    this.skipped = const [],
    this.text,
    this.consumption,
  });

  final List<ShareFile> files;
  final List<SkippedShare> skipped;
  final String? text;

  /// 谁在消费这份分享（原生侧的临时拷贝何时可以删）。
  final ShareConsumption? consumption;

  /// 填进输入框的文字。
  String get composedText => text ?? '';
}

/// 跳过的一份，以及原因。
class SkippedShare {
  const SkippedShare(this.name, this.reason);

  final String? name;
  final ShareSkipReason reason;
}

enum ShareSkipReason { tooLarge, tooMany, unsupportedType, unreadable }

/// 消费完毕的通知（原生侧据此清掉缓存里的拷贝）。
class ShareConsumption {
  const ShareConsumption();

  Future<void> finish() async {}
}
