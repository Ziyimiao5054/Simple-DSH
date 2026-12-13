// 一个通用的删除/清空确认框（原来借自 DS Bot 的 bot_sheets，DS Bot 已删除）。

import 'package:flutter/material.dart';

import '../../l10n/l10n.dart';

/// 问一句再删：返回 true 表示用户确认。
Future<bool> confirmDelete(
  BuildContext context, {
  required String title,
  String? body,
  String? confirmLabel,
}) async {
  final l10n = context.l10n;
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: body == null ? null : Text(body),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text(l10n.commonCancel)),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(confirmLabel ?? l10n.commonDelete),
        ),
      ],
    ),
  );
  return ok ?? false;
}
