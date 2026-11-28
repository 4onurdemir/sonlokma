import 'dart:async';
import 'dart:ui' show Brightness;

import 'package:flutter_test/flutter_test.dart';
import 'package:gunsonu/core/config/app_info.dart';
import 'package:gunsonu/core/theme/app_colors.dart';

/// Bütün testlerden önce çalışır. Görünen ad gerçek cihazda Android etiketinden okunur
/// (`strings.xml` → `app_name`); testte platform olmadığı için burada bir kez atanır.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  AppInfo.name = 'Son Dilim';
  AppInfo.buildNumber = 1;
  // Palet global durumdur: her testten sonra açık palete dön (testler arası sızıntı olmasın).
  tearDown(() => AppColors.apply(Brightness.light));
  await testMain();
}
