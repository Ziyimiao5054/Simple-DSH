// prism_ui 自己的组件（菜单、搜索框、输入框）会读一份它们自己的文案，
// 拿不到就直接断言失败。这里把 dsh 的 L10n 接上去，只做搬运。

import 'package:flutter/widgets.dart';
import 'package:prism_ui/prism_ui.dart' as prism;

import '../../l10n/l10n.dart';

class _PrismLocalizations implements prism.UiLocalizations {
  const _PrismLocalizations(this._l);

  final L10n _l;

  @override
  String get back => _l.prismBack;

  @override
  String get cancel => _l.prismCancel;

  @override
  String get clearSearch => _l.prismClearSearch;

  @override
  String get close => _l.prismClose;

  @override
  String get copy => _l.prismCopy;

  @override
  String get cut => _l.prismCut;

  @override
  String get dialog => _l.prismDialog;

  @override
  String get hidePassword => _l.prismHidePassword;

  @override
  String get more => _l.prismMore;

  @override
  String get noSearchResults => _l.prismNoSearchResults;

  @override
  String get paste => _l.prismPaste;

  @override
  String get reset => _l.prismReset;

  @override
  String get search => _l.prismSearch;

  @override
  String get select => _l.prismSelect;

  @override
  String get selectAll => _l.prismSelectAll;

  @override
  String get showLess => _l.prismShowLess;

  @override
  String get showMore => _l.prismShowMore;

  @override
  String get showPassword => _l.prismShowPassword;

  @override
  String get sort => _l.prismSort;

  @override
  String get submit => _l.prismSubmit;
}

/// 把 prism_ui 的文案委托挂在 `MaterialApp.localizationsDelegates` 上。
class PrismLocalizationsDelegate extends LocalizationsDelegate<prism.UiLocalizations> {
  const PrismLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) => true;

  /// 本地化机制可能递进任何 locale（en_US、zh_Hant…），dsh 只有 zh_CN 与 en 两份。
  @override
  Future<prism.UiLocalizations> load(Locale locale) async =>
      _PrismLocalizations(lookupL10n(AppLocale.resolve(locale, null)));

  @override
  bool shouldReload(PrismLocalizationsDelegate old) => false;
}
