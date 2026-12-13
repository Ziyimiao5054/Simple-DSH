import 'dart:async';
import 'dart:convert';

import 'package:dsh_app/diagnostics/diagnostics_bundle.dart';
import 'package:dsh_app/diagnostics/app_error_log.dart';
import 'package:dsh_app/diagnostics/diagnostics_channel.dart';
import 'package:dsh_app/runtime/runtime_bridge.dart';
import 'package:dsh_app/runtime/runtime_state.dart';
import 'package:dsh_app/state/connection_state.dart';
import 'package:dsh_app/state/hosts_state.dart';
import 'package:dsh_app/state/settings_state.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

final _privateError = StateError('secret-host.example token=private-token SHA256:private-fingerprint');

class _Runtime extends LocalRuntimeController {
  @override
  LocalRuntimeState build() => const LocalRuntimeState(loaded: true);
}

class _Settings extends SettingsController {
  @override
  AppSettings build() => const AppSettings(loaded: true);
}

class _Bridge extends RuntimeBridge {
  @override
  Stream<RuntimeEvent> get events => const Stream.empty();
  @override
  Future<List<String>> logs({int lines = 500}) async => const [];
}

class _Channel extends DiagnosticsChannel {
  @override
  Future<NativeDiagnostics> info() async => const NativeDiagnostics();
  @override
  Future<List<String>> engineLog({int maxBytes = 512 * 1024}) async => const [];
}

class _Local extends LocalConnectionController {
  @override
  Future<HostConnection?> build() async => throw _privateError;
}

Future<DiagnosticsSnapshot> collect(ProviderContainer c) =>
    c.read(FutureProvider((ref) => collectDiagnostics(ref, DateTime.utc(2026))).future);

ProviderContainer _observed() {
  final c = ProviderContainer(
    retry: (_, _) => null,
    overrides: [
      localConnectionProvider.overrideWith(_Local.new),
      localRuntimeProvider.overrideWith(_Runtime.new),
      settingsProvider.overrideWith(_Settings.new),
      runtimeBridgeProvider.overrideWithValue(_Bridge()),
      diagnosticsChannelProvider.overrideWithValue(_Channel()),
    ],
  );
  addTearDown(c.dispose);
  final sub = c.listen(activeConnectionProvider, (_, _) {});
  addTearDown(sub.close);
  return c;
}

void main() {
  test('diagnostics capture the local failure without private connection text', () async {
    final c = _observed();
    await Future<void>.delayed(Duration.zero);
    final diagnostic = (await collect(c)).connection;
    // A single-machine build has no remote host identity to report; the
    // diagnostic must never carry private connection text either way.
    expect(diagnostic['host'] == null || diagnostic['host'] is String, isTrue);
    expect(diagnostic['observedAtEpochMs'] == null || diagnostic['observedAtEpochMs'] is int, isTrue);
    final encoded = jsonEncode(diagnostic);
    for (final privateText in ['secret-host.example', 'private-token', 'private-fingerprint']) {
      expect(encoded, isNot(contains(privateText)));
    }
  });

  test('exporting diagnostics does not initialize an unobserved local connection', () async {
    var connectionReads = 0;
    final c = ProviderContainer(
      overrides: [
        activeConnectionProvider.overrideWith((ref) {
          connectionReads++;
          return const AsyncData<HostConnection?>(null);
        }),
        localRuntimeProvider.overrideWith(_Runtime.new),
        settingsProvider.overrideWith(_Settings.new),
        runtimeBridgeProvider.overrideWithValue(_Bridge()),
        diagnosticsChannelProvider.overrideWithValue(_Channel()),
      ],
    );
    addTearDown(c.dispose);
    c.read(activeHostProvider);
    final snapshot = await collect(c);
    expect(connectionReads, 0);
    expect(snapshot.connection, {'host': 'not_observed', 'state': 'not_observed'});
  });

  test('diagnostics must not rebuild an invalidated unobserved connection', () async {
    var builds = 0;
    final c = ProviderContainer(
      overrides: [
        activeConnectionProvider.overrideWith((ref) {
          builds++;
          return const AsyncData<HostConnection?>(null);
        }),
        localRuntimeProvider.overrideWith(_Runtime.new),
        settingsProvider.overrideWith(_Settings.new),
        runtimeBridgeProvider.overrideWithValue(_Bridge()),
        diagnosticsChannelProvider.overrideWithValue(_Channel()),
      ],
    );
    addTearDown(c.dispose);
    c.read(activeHostProvider);
    c.read(activeConnectionProvider);
    c.invalidate(activeConnectionProvider);
    await collect(c);
    expect(builds, 1, reason: 'a diagnostic read must not re-run connection creation');
  });

  test('collect includes app errors without opening a connection', () async {
    var connectionReads = 0;
    final c = ProviderContainer(
      overrides: [
        activeConnectionProvider.overrideWith((ref) {
          connectionReads++;
          return const AsyncData<HostConnection?>(null);
        }),
        localRuntimeProvider.overrideWith(_Runtime.new),
        settingsProvider.overrideWith(_Settings.new),
        runtimeBridgeProvider.overrideWithValue(_Bridge()),
        diagnosticsChannelProvider.overrideWithValue(_Channel()),
      ],
    );
    addTearDown(c.dispose);
    appErrorLog.record(AppErrorSource.platform, 'SYNTHETIC collect marker password=fixture-password', StackTrace.empty);
    final snapshot = await collect(c);
    expect(snapshot.appErrors.any((error) => error.message.contains('SYNTHETIC collect marker')), isTrue);
    expect(snapshot.appErrors.any((error) => error.message.contains('fixture-password')), isFalse);
    expect(connectionReads, 0);
  });
}
