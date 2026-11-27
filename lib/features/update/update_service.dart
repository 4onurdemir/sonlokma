import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';

import '../../core/config/app_info.dart';
import '../../core/config/env.dart';

/// Sunucudaki `downloads/version.json`:
/// `{ "version_code": 2, "version_name": "1.0.1", "min_version_code": 1, "apk_url": "gunsonu-2.apk", "notes": "…" }`
@immutable
class UpdateInfo {
  const UpdateInfo({
    required this.versionCode,
    required this.versionName,
    required this.minVersionCode,
    required this.apkUrl,
    required this.notes,
  });

  final int versionCode;
  final String versionName;
  final int minVersionCode;

  /// Mutlak adres; göreli `apk_url` version.json'ın adresine göre çözülür.
  final Uri apkUrl;
  final String notes;

  bool isNewerThan(int build) => versionCode > build;

  /// Kurulu build `min_version_code` altında: güncelleme ertelenemez.
  bool isMandatoryFor(int build) => build < minVersionCode;

  /// [body] JSON metni ya da çözülmüş nesne. Eksik/bozuk içerik → `null`.
  static UpdateInfo? tryParse(Object? body, {required Uri source}) {
    try {
      final json = body is String ? jsonDecode(body) : body;
      if (json is! Map) return null;
      final code = json['version_code'];
      final min = json['min_version_code'] ?? 0;
      final apk = json['apk_url'];
      if (code is! int || min is! int || apk is! String || apk.trim().isEmpty) return null;
      final apkUrl = source.resolve(apk.trim());
      if (!apkUrl.isScheme('https') && !apkUrl.isScheme('http')) return null;
      return UpdateInfo(
        versionCode: code,
        versionName: json['version_name']?.toString() ?? '',
        minVersionCode: min,
        apkUrl: apkUrl,
        notes: json['notes']?.toString() ?? '',
      );
    } on FormatException {
      return null;
    }
  }
}

/// Güncelleme kontrolü, APK indirme ve Android paket yükleyicisini açma.
class UpdateService {
  UpdateService({
    required this.dio,
    required String versionUrl,
    required this.currentBuild,
    this.enabled = true,
    this.now = DateTime.now,
  }) : _source = Uri.tryParse(versionUrl);

  static const Duration checkInterval = Duration(hours: 1);

  final Dio dio;
  final Uri? _source;
  final int currentBuild;
  final bool enabled;
  final DateTime Function() now;

  DateTime? _lastCheck;
  bool _checking = false;

  /// Kurulu build'den yeni sürüm varsa döner; yoksa `null`.
  ///
  /// Ağ hatası, 404, zaman aşımı, bozuk JSON → sessizce `null`. Sunucudan yanıt alındıktan sonra [checkInterval]
  /// dolmadan yeniden sorulmaz ("Sonra" denince aynı oturumda tekrar çıkmaması da buna dayanır); yanıt alınamadıysa
  /// uygulama bir sonraki öne gelişinde yeniden dener.
  Future<UpdateInfo?> check() async {
    final source = _source;
    if (!enabled || source == null || !source.hasScheme || _checking) return null;
    final last = _lastCheck;
    if (last != null && now().difference(last) < checkInterval) return null;
    _checking = true;
    try {
      final response = await dio.getUri<String>(source, options: Options(responseType: ResponseType.plain));
      _lastCheck = now();
      final info = UpdateInfo.tryParse(response.data, source: source);
      if (info == null) return null;
      if (info.isNewerThan(currentBuild)) return info;
      await _clearDownloads(); // güncel: kurulmuş APK önbellekte yer tutmasın
      return null;
    } catch (_) {
      return null;
    } finally {
      _checking = false;
    }
  }

  /// APK'yı önbellek dizinine indirir; aynı sürüm daha önce tam indiyse yeniden indirmez.
  /// Hata [DioException] / [FileSystemException] olarak fırlar.
  Future<File> download(
    UpdateInfo info, {
    required void Function(double? progress) onProgress,
    CancelToken? cancelToken,
  }) async {
    final dir = await _downloadDir();
    final file = File('${dir.path}/${info.versionCode}.apk');
    if (file.existsSync()) return file;
    await _clearDownloads();
    await dir.create(recursive: true);
    // Önce `.part`: yarım kalan indirme hiçbir zaman kurulabilir dosya adını almaz.
    final part = File('${file.path}.part');
    await dio.downloadUri(
      info.apkUrl,
      part.path,
      cancelToken: cancelToken,
      // Toplam süre sınırı yok; yalnız veri akışı 30 sn kesilirse zaman aşımı.
      options: Options(receiveTimeout: const Duration(seconds: 30)),
      onReceiveProgress: (received, total) => onProgress(total > 0 ? received / total : null),
    );
    return part.rename(file.path);
  }

  /// Android paket yükleyicisini açar (ilk seferde "bu kaynaktan yüklemeye izin ver" ekranını Android gösterir).
  /// Açılamazsa dosyayı siler (bir sonraki deneme yeniden indirir) ve `false` döner.
  Future<bool> install(File apk) async {
    final result = await OpenFilex.open(apk.path, type: 'application/vnd.android.package-archive');
    if (result.type == ResultType.done) return true;
    await _clearDownloads();
    return false;
  }

  Future<Directory> _downloadDir() async => Directory('${(await getTemporaryDirectory()).path}/update');

  Future<void> _clearDownloads() async {
    try {
      final dir = await _downloadDir();
      if (dir.existsSync()) await dir.delete(recursive: true);
    } catch (_) {
      // Temizlik başarısızsa önemli değil; önbelleği Android de boşaltabilir.
    }
  }
}

final updateServiceProvider = Provider<UpdateService>((ref) {
  // Kimlik doğrulamalı ApiClient değil: statik dosyaya oturum belirteci gönderilmez; kısa zaman aşımı.
  final dio = Dio(BaseOptions(connectTimeout: const Duration(seconds: 8), receiveTimeout: const Duration(seconds: 8)));
  ref.onDispose(dio.close);
  return UpdateService(
    dio: dio,
    versionUrl: AppEnv.updateUrl,
    currentBuild: AppInfo.buildNumber,
    // Play Store yok, APK siteden kurulur: yalnız Android'de; mock modda kapalı.
    enabled: !AppEnv.useMock && Platform.isAndroid,
  );
});
