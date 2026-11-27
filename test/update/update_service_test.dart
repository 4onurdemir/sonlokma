import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gunsonu/core/config/env.dart';
import 'package:gunsonu/features/update/update_service.dart';

/// Ağa çıkmayan sahte taşıyıcı: her isteğe [body]/[status] döner, [fail] ise bağlantı hatası verir.
class _FakeAdapter implements HttpClientAdapter {
  String body = '';
  int status = 200;
  bool fail = false;
  int calls = 0;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    calls++;
    if (fail) throw DioException.connectionError(requestOptions: options, reason: 'ağ yok');
    return ResponseBody.fromBytes(utf8.encode(body), status);
  }

  @override
  void close({bool force = false}) {}
}

String _json({int code = 2, int? min = 1, Object? apk = 'son-dilim-1.0.1.apk'}) => jsonEncode({
  'version_code': code,
  'version_name': '1.0.1',
  'min_version_code': ?min,
  'apk_url': apk,
  'notes': 'Hata düzeltmeleri: "sepet" & ödeme',
});

void main() {
  final source = Uri.parse('https://sondilim.com/downloads/version.json');

  group('UpdateInfo.tryParse', () {
    test('göreli apk_url version.json adresine göre çözülür', () {
      final info = UpdateInfo.tryParse(_json(), source: source)!;
      expect(info.versionCode, 2);
      expect(info.versionName, '1.0.1');
      expect(info.minVersionCode, 1);
      expect(info.notes, 'Hata düzeltmeleri: "sepet" & ödeme');
      expect(info.apkUrl.toString(), 'https://sondilim.com/downloads/son-dilim-1.0.1.apk');
    });

    test('kökten göreli ve mutlak apk_url', () {
      expect(
        UpdateInfo.tryParse(_json(apk: '/apk/a.apk'), source: source)!.apkUrl.toString(),
        'https://sondilim.com/apk/a.apk',
      );
      expect(
        UpdateInfo.tryParse(_json(apk: 'https://cdn.ornek.dev/a.apk'), source: source)!.apkUrl.toString(),
        'https://cdn.ornek.dev/a.apk',
      );
    });

    test('çözülmüş Map de kabul edilir; min_version_code yoksa 0', () {
      final info = UpdateInfo.tryParse(jsonDecode(_json(min: null)), source: source)!;
      expect(info.minVersionCode, 0);
    });

    test('bozuk ya da eksik içerik → null', () {
      expect(UpdateInfo.tryParse('<html>404</html>', source: source), isNull);
      expect(UpdateInfo.tryParse('', source: source), isNull);
      expect(UpdateInfo.tryParse(null, source: source), isNull);
      expect(UpdateInfo.tryParse('[1,2]', source: source), isNull);
      expect(UpdateInfo.tryParse('{"version_code":"2","apk_url":"a.apk"}', source: source), isNull);
      expect(UpdateInfo.tryParse(_json(apk: ''), source: source), isNull);
      expect(UpdateInfo.tryParse(_json(apk: 7), source: source), isNull);
      expect(UpdateInfo.tryParse(_json(apk: 'file:///sdcard/a.apk'), source: source), isNull);
    });

    test('sürüm karşılaştırma: yeni mi, zorunlu mu', () {
      final info = UpdateInfo.tryParse(_json(code: 5, min: 3), source: source)!;
      expect(info.isNewerThan(4), isTrue);
      expect(info.isNewerThan(5), isFalse);
      expect(info.isNewerThan(6), isFalse);
      expect(info.isMandatoryFor(2), isTrue);
      expect(info.isMandatoryFor(3), isFalse);
      expect(info.isMandatoryFor(4), isFalse);
    });
  });

  group('AppEnv.resolveUpdateUrl', () {
    test('API kökünden türetilir; UPDATE_URL verilmişse o', () {
      expect(
        AppEnv.resolveUpdateUrl('', 'https://sondilim.com/api/v1/app'),
        'https://sondilim.com/downloads/version.json',
      );
      expect(
        AppEnv.resolveUpdateUrl('', 'http://10.0.2.2:8000/api/v1/app'),
        'http://10.0.2.2:8000/downloads/version.json',
      );
      expect(
        AppEnv.resolveUpdateUrl('https://x.dev/v.json', 'https://sondilim.com/api/v1/app'),
        'https://x.dev/v.json',
      );
    });
  });

  group('UpdateService.check', () {
    late _FakeAdapter adapter;
    late DateTime clock;

    UpdateService service({int build = 1, bool enabled = true}) => UpdateService(
      dio: Dio()..httpClientAdapter = adapter,
      versionUrl: source.toString(),
      currentBuild: build,
      enabled: enabled,
      now: () => clock,
    );

    setUp(() {
      adapter = _FakeAdapter()..body = _json();
      clock = DateTime(2026, 11, 28, 9);
    });

    test('yeni sürüm döner; saat dolmadan yeniden sormaz', () async {
      final s = service();
      expect((await s.check())?.versionCode, 2);
      clock = clock.add(const Duration(minutes: 59));
      expect(await s.check(), isNull);
      expect(adapter.calls, 1);
      clock = clock.add(const Duration(minutes: 2));
      expect((await s.check())?.versionCode, 2);
      expect(adapter.calls, 2);
    });

    test('ağ hatası, 404 ve bozuk JSON sessizce null', () async {
      final s = service();
      adapter.fail = true;
      expect(await s.check(), isNull);
      adapter
        ..fail = false
        ..status = 404
        ..body = 'Not Found';
      expect(await s.check(), isNull);
      // Yanıt alınamadıysa saatlik sınır başlamaz: bir sonraki öne gelişte yeniden denenir.
      adapter
        ..status = 200
        ..body = '{bozuk';
      expect(await s.check(), isNull);
      expect(adapter.calls, 3);
    });

    test('kapalıyken (mock mod / Android dışı) istek atılmaz', () async {
      expect(await service(enabled: false).check(), isNull);
      expect(adapter.calls, 0);
    });
  });
}
