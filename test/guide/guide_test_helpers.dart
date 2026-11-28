import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gunsonu/core/api/token_storage.dart';
import 'package:gunsonu/core/theme/app_theme.dart';

/// Bellekte bayrak deposu (güvenli depo kanalı testte yok).
class FakeFlagStorage extends TokenStorage {
  final flags = <String, bool>{};

  @override
  Future<bool> readFlag(String key) async => flags[key] ?? false;

  @override
  Future<void> writeFlag(String key, bool value) async => value ? flags[key] = true : flags.remove(key);
}

Future<void> pumpGuide(WidgetTester tester, Widget home, {Size size = const Size(1080, 2400), double dpr = 2.5}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = dpr;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(theme: AppTheme.light(), home: home));
  await tester.pumpAndSettle();
}
