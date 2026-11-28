import 'package:package_info_plus/package_info_plus.dart';

/// Kurulu paketin görünen adı ve build numarası; `main` içinde `runApp`'ten önce bir kez okunur.
///
/// Görünen adın TEK kaynağı Android etiketidir: `android/app/src/main/res/values/strings.xml` → `app_name`.
/// Dart tarafında ad yazılmaz; metinler [name] üzerinden okur.
abstract final class AppInfo {
  static String name = '';

  /// Açılış ekranındaki slogan.
  static const String slogan = 'Son dilim de değerlendirilsin. Gün sonu lezzetleri, uygun fiyata.';

  /// `pubspec.yaml` `version: x.y.z+N` içindeki N (Android `versionCode`).
  static int buildNumber = 0;

  /// `pubspec.yaml` `version: x.y.z+N` içindeki x.y.z.
  static String version = '';

  static Future<void> load() async {
    final info = await PackageInfo.fromPlatform();
    name = info.appName;
    version = info.version;
    buildNumber = int.tryParse(info.buildNumber) ?? 0;
  }
}
