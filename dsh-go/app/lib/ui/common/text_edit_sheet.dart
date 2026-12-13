// 一个改名字的小输入框（原来借自 DS Bot 的 bot_sheets，DS Bot 已删除）。

import 'package:flutter/material.dart';

import '../../l10n/l10n.dart';

/// 弹一个输入框改一段文字：返回改好的文本，取消返回 null。
Future<String?> showTextEditSheet(
  BuildContext context, {
  required String title,
  String initial = '',
  String? hint,
  String? confirmLabel,
}) {
  final controller = TextEditingController(text: initial);
  return showDialog<String>(
    context: context,
    builder: (context) {
      final l10n = context.l10n;
      return AlertDialog(
        title: Text(title),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: InputDecoration(hintText: hint),
          onSubmitted: (value) => Navigator.of(context).pop(value),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(l10n.commonCancel)),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(controller.text),
            child: Text(confirmLabel ?? l10n.commonSave),
          ),
        ],
      );
    },
  ).whenComplete(controller.dispose);
}
