import 'dart:async';

/// 全局测试入口：UI 测试与 golden 基准已移除，这里只把控制权交给各测试文件。
Future<void> testExecutable(FutureOr<void> Function() testMain) async => testMain();
