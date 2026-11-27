import 'dart:async';

import 'package:gunsonu/core/config/app_info.dart';

/// Bütün testlerden önce çalışır. Görünen ad gerçek cihazda Android etiketinden okunur
/// (`strings.xml` → `app_name`); testte platform olmadığı için burada bir kez atanır.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  AppInfo.name = 'Son Dilim';
  AppInfo.buildNumber = 1;
  await testMain();
}
