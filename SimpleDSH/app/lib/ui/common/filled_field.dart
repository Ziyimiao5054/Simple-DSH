// 填充式输入框:照 FlClash 那份免责声明里的"复述声明"输入框做的。
//
// 那块输入框的规矩(prism_ui 的 FilledInputTheme):圆角 20、内边距 16/12、
// 平时没有描边只靠一块抬起的底色成形,聚焦时描边变成主题色 2dp,报错时变红。
// 提示文字在框里当占位。

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class FilledTextField extends StatelessWidget {
  const FilledTextField({
    super.key,
    this.controller,
    this.hint,
    this.minLines,
    this.maxLines = 1,
    this.maxLength,
    this.enabled = true,
    this.error = false,
    this.keyboardType,
    this.inputFormatters,
    this.onChanged,
  });

  /// FlClash 的 AppCorner.lg。
  static const radius = 20.0;
  static const contentPadding = EdgeInsets.symmetric(horizontal: 16, vertical: 12);

  final TextEditingController? controller;
  final String? hint;
  final int? minLines;
  final int? maxLines;
  final int? maxLength;
  final bool enabled;

  /// 只把描边画成报错色;报错文字由调用方自己排。
  final bool error;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    InputBorder edge(Color? color, double width) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(radius),
      borderSide: color == null ? BorderSide.none : BorderSide(color: color, width: width),
    );
    return TextField(
      controller: controller,
      enabled: enabled,
      minLines: minLines,
      maxLines: maxLines,
      maxLength: maxLength,
      keyboardType: keyboardType,
      inputFormatters: inputFormatters,
      onChanged: onChanged,
      style: theme.textTheme.bodyMedium?.copyWith(color: scheme.onSurface),
      decoration: InputDecoration(
        hintText: hint,
        counterText: '',
        filled: true,
        // FlClash 用"抬起的表面"当底色:浅色比页面亮一级,深色也亮一级。
        fillColor: dark ? scheme.surfaceContainerHigh : scheme.surfaceContainerLowest,
        contentPadding: contentPadding,
        border: edge(null, 0),
        enabledBorder: edge(null, 0),
        disabledBorder: edge(null, 0),
        focusedBorder: edge(scheme.primary, 2),
        errorBorder: edge(scheme.error, 2),
        focusedErrorBorder: edge(scheme.error, 2),
        hintStyle: theme.textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
        isDense: false,
      ),
      cursorColor: scheme.primary,
    );
  }
}
