import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gunsonu/core/mock/mock_data.dart';
import 'package:gunsonu/core/utils/location_service.dart';
import 'package:gunsonu/features/orders/presentation/screens/m7_siparislerim_screen.dart';
import 'package:gunsonu/features/orders/presentation/screens/m7a_siparis_detay_screen.dart';

import 'test_harness.dart';

const _openOrder = '01MOCKORDER000000000000003'; // aralık şu an açık (saat 18:00, 17:50–18:50)

Future<void> _openDetail(WidgetTester tester, String id, {LocationService? location}) => pumpScreen(
  tester,
  path: '/siparis/:id',
  initialLocation: '/siparis/$id',
  location: location,
  builder: (s) => M7aSiparisDetayScreen(orderId: s.pathParameters['id']!, pollInterval: const Duration(hours: 1)),
);

void main() {
  testWidgets('M7 aktif liste ve Geçmiş sekmesi', (tester) async {
    await pumpScreen(tester, path: '/siparislerim', builder: (_) => const M7SiparislerimScreen());
    expect(find.text('Siparişlerim'), findsOneWidget);
    expect(find.text('Çikolatalı yaş pasta (8 kişilik)'), findsOneWidget);
    expect(find.text('Kruvasan ve poğaça (6 adet)'), findsOneWidget);

    await tester.tap(find.text('Geçmiş'));
    await settle(tester);
    expect(find.text('Teslim alındı'), findsOneWidget);
    expect(find.text('Gelmedin'), findsOneWidget);
    await tester.tap(find.text('Puanla'));
    await settle(tester);
    expect(find.text('nav:/siparis/01MOCKORDER000000000000002/puanla'), findsOneWidget);
  });

  testWidgets('M7.a kilitli QR: kod gizli, Dükkândayım pasif', (tester) async {
    await _openDetail(tester, MockIds.order);
    expect(find.byKey(const Key('m7a-qr-locked')), findsOneWidget);
    expect(find.text("QR 20:00'de açılır"), findsOneWidget);
    expect(find.text('Teslim aralığında aktif olur.'), findsOneWidget);
    expect(find.text('4'), findsNothing);
  });

  testWidgets('M7.a açık QR: 4 haneli kod görünür', (tester) async {
    await _openDetail(tester, _openOrder);
    expect(find.byKey(const Key('m7a-qr-open')), findsOneWidget);
    for (final d in ['2', '6', '0', '4']) {
      expect(find.text(d), findsOneWidget);
    }
    expect(find.text("Esnafa QR'ı okut ya da kodu söyle."), findsOneWidget);
  });

  testWidgets('M7.b Dükkândayım: yakınsa başarı, kayıt satırı görünür', (tester) async {
    await _openDetail(tester, _openOrder, location: FakeLocationService(lat: 41.0031, lng: 28.7262));
    await tester.tap(find.byKey(const Key('m7a-checkin')));
    await settle(tester);
    expect(find.text('Dükkânda olduğunu esnafa bildirdik.'), findsOneWidget);
    await tester.tap(find.text('Tamam'));
    await settle(tester);
    expect(find.textContaining('Dükkânda olduğunu bildirdin'), findsOneWidget);
  });

  testWidgets('M7.b Dükkândayım: uzaksa uyarı', (tester) async {
    await _openDetail(tester, _openOrder, location: FakeLocationService(lat: 41.03, lng: 28.75));
    await tester.tap(find.byKey(const Key('m7a-checkin')));
    await settle(tester);
    expect(find.textContaining('Dükkâna uzak görünüyorsun'), findsOneWidget);
  });

  testWidgets('M7.b konum izni yok', (tester) async {
    await _openDetail(tester, _openOrder, location: FakeLocationService(access: LocationAccess.deniedForever));
    await tester.tap(find.byKey(const Key('m7a-checkin')));
    await settle(tester);
    expect(find.text('Check-in için konum izni gerekli.'), findsOneWidget);
    expect(find.text('Ayarları aç'), findsOneWidget);
  });

  testWidgets('M7.c iptal dialogu → iptal edildi', (tester) async {
    await _openDetail(tester, MockIds.order);
    await tester.scrollUntilVisible(find.byKey(const Key('m7a-cancel')), 300);
    await tester.ensureVisible(find.byKey(const Key('m7a-cancel')));
    await settle(tester);
    await tester.tap(find.byKey(const Key('m7a-cancel')));
    await settle(tester);
    expect(find.text('Siparişi iptal et?'), findsOneWidget);
    expect(find.text("495 TL'nin tamamı kartına iade edilecek. Bu işlem geri alınamaz."), findsOneWidget);
    await tester.tap(find.text('İptal et'));
    await settle(tester);
    expect(find.text('Siparişin iptal edildi, iade başlatıldı.'), findsOneWidget);
    expect(find.text('İptal edildi'), findsOneWidget);
  });
}
