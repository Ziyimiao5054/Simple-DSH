import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/l10n.dart';
import '../../state/locale_state.dart';
import '../theme/app_icons.dart';
import 'settings_widgets.dart';

/// 设置 → 外观: 语言 (跟随系统 / 简体中文 / English).
///
/// 行尾只显示当前的语言名,点开是从值上展开的菜单 —— 照 FlClash 的语言设置。
/// 语言名写它自己的语言,和系统选择器一样。
class LanguageSettingsTile extends ConsumerWidget {
  const LanguageSettingsTile({super.key, this.tint = 0});

  final int tint;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final language = ref.watch(appLanguageProvider);
    return SettingsOptionsTile<AppLanguage>(
      key: const ValueKey('settings-language'),
      icon: AppIcons.translate,
      spot: Spots.language,
      options: const [AppLanguage.system, AppLanguage.zh, AppLanguage.en],
      selected: language,
      labelOf: (v) => switch (v) {
        AppLanguage.system => l10n.localeSystem,
        AppLanguage.zh => l10n.localeZh,
        AppLanguage.en => l10n.localeEn,
      },
      onChanged: (v) => unawaited(ref.read(appLanguageProvider.notifier).set(v)),
    );
  }
}
