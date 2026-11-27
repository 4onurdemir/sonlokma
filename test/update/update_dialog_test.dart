import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gunsonu/core/theme/app_theme.dart';
import 'package:gunsonu/features/update/update_dialog.dart';
import 'package:gunsonu/features/update/update_service.dart';

final _update = UpdateInfo(
  versionCode: 2,
  versionName: '1.0.1',
  minVersionCode: 1,
  apkUrl: Uri.parse('https://sondilim.com/downloads/son-dilim-1.0.1.apk'),
  notes: 'Hata düzeltmeleri',
);

/// Ağa ve platforma çıkmayan sahte servis.
class _FakeService extends UpdateService {
  _FakeService({this.pending})
    : super(dio: Dio(), versionUrl: 'https://sondilim.com/downloads/version.json', currentBuild: 1);

  final UpdateInfo? pending;
  Completer<File>? downloading;
  int downloads = 0;
  int installs = 0;
  bool cancelled = false;

  @override
  Future<UpdateInfo?> check() async => pending;

  @override
  Future<File> download(UpdateInfo info, {required void Function(double?) onProgress, CancelToken? cancelToken}) {
    downloads++;
    onProgress(0.42);
    unawaited(cancelToken?.whenCancel.then((_) => cancelled = true));
    return (downloading = Completer<File>()).future;
  }

  @override
  Future<bool> install(File apk) async {
    installs++;
    return true;
  }
}

Future<void> _pump(WidgetTester tester, _FakeService service, Widget child) => tester.pumpWidget(
  ProviderScope(
    overrides: [updateServiceProvider.overrideWithValue(service)],
    child: MaterialApp(theme: AppTheme.light(), home: child),
  ),
);

void main() {
  testWidgets('isteğe bağlı sürüm: sürüm adı, notlar, Güncelle ve Sonra', (tester) async {
    var later = 0;
    await _pump(tester, _FakeService(), UpdateDialog(update: _update, mandatory: false, onLater: () => later++));

    expect(find.text('Yeni sürüm var'), findsOneWidget);
    expect(find.text('Sürüm 1.0.1'), findsOneWidget);
    expect(find.text('Hata düzeltmeleri'), findsOneWidget);
    expect(find.text('Güncelle'), findsOneWidget);

    await tester.tap(find.text('Sonra'));
    expect(later, 1);
  });

  testWidgets('zorunlu sürüm: Sonra yok', (tester) async {
    await _pump(tester, _FakeService(), UpdateDialog(update: _update, mandatory: true, onLater: () {}));

    expect(find.text('Güncelle'), findsOneWidget);
    expect(find.text('Sonra'), findsNothing);
    expect(find.textContaining('kurman gerekiyor'), findsOneWidget);
  });

  testWidgets('Güncelle: yüzde gösterir, biter bitmez yükleyiciyi açar; ikinci basış yeniden indirmez', (tester) async {
    final service = _FakeService();
    await _pump(tester, service, UpdateDialog(update: _update, mandatory: true, onLater: () {}));

    await tester.tap(find.text('Güncelle'));
    await tester.pump();
    expect(find.text('İndiriliyor… %42'), findsOneWidget);
    expect(find.text('Güncelle'), findsNothing);
    expect(find.textContaining('Bu kaynaktan izin ver'), findsOneWidget);

    service.downloading!.complete(File('/tmp/2.apk'));
    await tester.pump();
    await tester.pump();
    expect(service.installs, 1);

    await tester.tap(find.text('Güncelle'));
    await tester.pump();
    expect(service.downloads, 1);
    expect(service.installs, 2);
  });

  testWidgets('indirme hatası: mesaj ve Tekrar dene', (tester) async {
    final service = _FakeService();
    await _pump(tester, service, UpdateDialog(update: _update, mandatory: false, onLater: () {}));

    await tester.tap(find.text('Güncelle'));
    await tester.pump();
    service.downloading!.completeError(const SocketException('ağ yok'));
    await tester.pump();
    await tester.pump();

    expect(find.textContaining('Güncelleme indirilemedi'), findsOneWidget);
    expect(find.text('Sonra'), findsOneWidget);
    await tester.tap(find.text('Tekrar dene'));
    await tester.pump();
    expect(service.downloads, 2);
  });

  testWidgets('UpdateGate: yeni sürümde diyaloğu uygulamanın üstüne çizer; Sonra kapatır ve indirmeyi iptal eder', (
    tester,
  ) async {
    final service = _FakeService(pending: _update);
    await _pump(tester, service, const UpdateGate(child: Text('uygulama')));
    await tester.pump();

    expect(find.text('uygulama'), findsOneWidget);
    expect(find.text('Yeni sürüm var'), findsOneWidget);

    await tester.tap(find.text('Güncelle'));
    await tester.pump();
    await tester.tap(find.text('Sonra'));
    await tester.pump();
    await tester.pump();

    expect(find.text('Yeni sürüm var'), findsNothing);
    expect(service.cancelled, isTrue);
  });

  testWidgets('UpdateGate: zorunlu güncellemede geri tuşu diyaloğu kapatmaz', (tester) async {
    final mandatory = UpdateInfo(
      versionCode: 5,
      versionName: '1.0.4',
      minVersionCode: 3,
      apkUrl: _update.apkUrl,
      notes: '',
    );
    await _pump(tester, _FakeService(pending: mandatory), const UpdateGate(child: Text('uygulama')));
    await tester.pump();
    expect(find.text('Sonra'), findsNothing);

    await tester.binding.handlePopRoute();
    await tester.pump();
    expect(find.text('Yeni sürüm var'), findsOneWidget);
  });
}
