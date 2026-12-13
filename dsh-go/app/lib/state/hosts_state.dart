import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../l10n/l10n.dart';

/// The only kind of DSH host: the on-device engine.
enum HostKind { local }

/// Identifies the host the app talks to. Only the on-device engine remains.
class HostRef {
  const HostRef._();

  static const local = HostRef._();

  HostKind get kind => HostKind.local;

  bool get isLocal => true;

  /// Stable key for saved preferences, deep links and cache paths.
  String get id => 'local';

  /// Display name; the local engine is always labelled by the app.
  String get name => appL10n.commonThisPhone;

  /// Persisted form used by notifications and launcher deep links.
  String encode() => id;

  static HostRef decode(String? encoded) => local;

  @override
  bool operator ==(Object other) => other is HostRef;

  @override
  int get hashCode => 0;

  @override
  String toString() => 'HostRef(local)';
}

/// Chat-header label for a connection: always 本机.
String hostLabel(HostKind kind, String? name) => appL10n.commonThisPhone;

/// The host the chat, session list and new chats use: always 本机.
final activeHostProvider = NotifierProvider<ActiveHostController, HostRef>(ActiveHostController.new);

/// Only the on-device engine remains: the state never leaves [HostRef.local].
/// The switch methods stay so callers that once changed hosts keep compiling.
class ActiveHostController extends Notifier<HostRef> {
  @override
  HostRef build() => HostRef.local;

  void select(HostRef host) {}
  void forget(bool Function(HostRef) predicate) {}
  Future<void> get ready async {}
}

/// No remote host has a custom name; the value is always absent on 本机.
final hostNameProvider = Provider.family<String?, HostRef>((ref, host) => null);
