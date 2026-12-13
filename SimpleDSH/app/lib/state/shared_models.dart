// 从磁盘读到的一个技能，与配置分享的限额。
//
// 原来在 share_code/share_models.dart 里；分享模块删除后，这两样被
// state/guest_fs.dart 用来读写引擎文件，所以留在最小形态。

/// 一个技能：名字与它的文件（相对路径 → 内容）。
class SharedSkill {
  const SharedSkill({required this.name, this.files = const {}});

  final String name;
  final Map<String, String> files;

  /// 一个技能最多几个文件、单个文件最多多少字符。
  static const maxFiles = 64;
  static const maxFileChars = 200000;

  /// 相对路径是否安全（不越界、不是绝对路径）。
  static bool isSafePath(String rel) {
    if (rel.isEmpty || rel.startsWith('/') || rel.contains('\\')) return false;
    for (final part in rel.split('/')) {
      if (part.isEmpty || part == '.' || part == '..') return false;
    }
    return true;
  }
}

/// 配置分享的上限。
abstract final class ProfileShare {
  /// AGENTS.md 最多多少字符。
  static const maxAgentsMdChars = 20000;
}
