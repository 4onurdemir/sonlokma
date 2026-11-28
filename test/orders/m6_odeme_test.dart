import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gunsonu/core/api/api_exception.dart';
import 'package:gunsonu/core/mock/mock_data.dart';
import 'package:gunsonu/core/models/domain.dart' show BusinessRules;
import 'package:gunsonu/features/listing/providers/listing_providers.dart';
import 'package:gunsonu/features/orders/data/card_validation.dart';
import 'package:gunsonu/features/orders/data/orders_mock_repository.dart';
import 'package:gunsonu/features/orders/data/uuid.dart';
import 'package:gunsonu/features/orders/presentation/screens/m6_odeme_screen.dart';
import 'package:gunsonu/features/orders/presentation/screens/m6b_siparis_alindi_screen.dart';
import 'package:gunsonu/features/orders/providers/orders_providers.dart';

import 'test_harness.dart';

Future<void> _openCheckout(WidgetTester tester) => pumpScreen(
  tester,
  path: '/odeme/:listingId',
  initialLocation: '/odeme/${MockIds.listing}',
  builder: (s) => M6OdemeScreen(listingId: s.pathParameters['listingId']!),
);

Future<void> _fillCard(WidgetTester tester, String number) async {
  await tester.tap(find.byKey(const Key('m6-pay')));
  await settle(tester);
  await tester.enterText(
    find.descendant(of: find.byKey(const Key('card-holder')), matching: find.byType(TextField)),
    'Elif Yıldız',
  );
  await tester.enterText(
    find.descendant(of: find.byKey(const Key('card-number')), matching: find.byType(TextField)),
    number,
  );
  await tester.enterText(
    find.descendant(of: find.byKey(const Key('card-expiry')), matching: find.byType(TextField)),
    '1230',
  );
  await tester.enterText(
    find.descendant(of: find.byKey(const Key('card-cvc')), matching: find.byType(TextField)),
    '123',
  );
  await settle(tester, 2);
}

void main() {
  group('kart doğrulama', () {
    test('biçimleme ve kurallar', () {
      expect(CardValidation.groupNumber('4111111111111111'), '4111 1111 1111 1111');
      expect(CardValidation.number('4111 1111 1111 1111'), isNull);
      expect(CardValidation.number('4111 1111'), isNotNull);
      expect(CardValidation.cvc('12'), 'CVC 3 haneli olmalı.');
      expect(CardValidation.expiry('12/30', now: DateTime(2026, 11)), isNull);
      expect(CardValidation.expiry('10/26', now: DateTime(2026, 11, 27)), 'Kartın son kullanma tarihi geçmiş.');
      expect(CardValidation.expiry('13/30'), isNotNull);
    });

    test('UUID v4 biçimi', () {
      final id = uuidV4();
      expect(RegExp(r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$').hasMatch(id), isTrue);
      expect(uuidV4(), isNot(id));
    });

    test('mock: aynı Idempotency-Key aynı siparişi döner, red kartı anahtarı tüketmez', () async {
      final repo = MockOrdersRepository(latency: Duration.zero, clock: () => todayAt(18));
      PlaceOrderInput input(String card) => PlaceOrderInput(
        listingId: MockIds.listing,
        quantity: 1,
        bringsContainer: true,
        allergenConsent: true,
        cardNumber: card,
        cardExpiry: '12/30',
        cardCvc: '123',
        cardHolder: 'Elif',
      );
      final key = uuidV4();
      await expectLater(
        repo.placeOrder(input('4000 0000 0000 0002'), idempotencyKey: key),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', 'card_declined')),
      );
      final a = await repo.placeOrder(input('4111111111111111'), idempotencyKey: key);
      final b = await repo.placeOrder(input('4111111111111111'), idempotencyKey: key);
      expect(a.id, b.id);
      expect(a.order.total, 495);
      expect(a.qrToken, isNull); // aralık 20:00'de başlıyor, saat 18:00
    });
  });

  testWidgets('M6: iptal süresi geçmişse "iptal edilemez" yazar, saatli iade vaadi yazmaz', (tester) async {
    await pumpScreen(
      tester,
      path: '/odeme/:listingId',
      initialLocation: '/odeme/${MockIds.listing}',
      builder: (s) => M6OdemeScreen(listingId: s.pathParameters['listingId']!),
      // Pencere çok geniş → son iptal anı kesin geçmişte (test saatinden bağımsız).
      rules: const BusinessRules(commissionRate: 12, cancelWindowMinutes: 60 * 24 * 30, maxPickupHours: 3),
    );
    final line = find.textContaining('Bu sipariş iptal edilemez.', findRichText: true);
    await tester.scrollUntilVisible(line, 200, scrollable: find.byType(Scrollable).first);
    expect(line, findsOneWidget);
    expect(find.textContaining('paranın tamamı iade edilir', findRichText: true), findsNothing);
  });

  testWidgets('M6: ilan yüklenemezse hata AppBar\'lı Scaffold içinde çizilir', (tester) async {
    await pumpScreen(
      tester,
      path: '/odeme/:listingId',
      initialLocation: '/odeme/${MockIds.listing}',
      builder: (s) => M6OdemeScreen(listingId: s.pathParameters['listingId']!),
      overrides: [listingProvider(MockIds.listing).overrideWithValue(const AsyncError('x', StackTrace.empty))],
    );
    expect(find.widgetWithText(AppBar, 'Ödeme'), findsOneWidget);
    expect(find.text('Tekrar dene'), findsOneWidget);
  });

  testWidgets('M6 özet açılır, Öde → M6.a; boş formda hatalar', (tester) async {
    await _openCheckout(tester);
    expect(find.text('Ödeme'), findsOneWidget);
    expect(find.text('Ödenecek'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Alerjen ve içerik sorumluluğunu kabul ettim.'), 200);
    expect(find.text('Alerjen ve içerik sorumluluğunu kabul ettim.'), findsOneWidget);

    await tester.tap(find.byKey(const Key('m6-pay')));
    await settle(tester);
    expect(find.text('Güvenli ödeme'), findsOneWidget);

    await tester.tap(find.byKey(const Key('m6a-pay')));
    await settle(tester);
    expect(find.text('Kart numarası 16 haneli olmalı.'), findsOneWidget);
    expect(find.text('CVC 3 haneli olmalı.'), findsOneWidget);
  });

  testWidgets('M6.a test kartı → M6.b rotası', (tester) async {
    await _openCheckout(tester);
    await _fillCard(tester, '4111111111111111');
    expect(find.text('4111 1111 1111 1111'), findsWidgets);
    await tester.tap(find.byKey(const Key('m6a-pay')));
    await settle(tester);
    expect(find.textContaining('nav:/siparis/'), findsOneWidget);
    expect(find.textContaining('/alindi'), findsOneWidget);
  });

  testWidgets('M6.a red kartı → M6.c Ödeme tamamlanamadı', (tester) async {
    await _openCheckout(tester);
    await _fillCard(tester, '4000000000000002');
    await tester.tap(find.byKey(const Key('m6a-pay')));
    await settle(tester);
    expect(find.text('Ödeme tamamlanamadı.'), findsOneWidget);
    expect(find.text('Kart limiti yetersiz.'), findsOneWidget);
    await tester.tap(find.byKey(const Key('m6c-retry')));
    await settle(tester);
    expect(find.text('Güvenli ödeme'), findsOneWidget);
  });

  testWidgets('M6.b sipariş alındı', (tester) async {
    await pumpScreen(
      tester,
      path: '/siparis/:id/alindi',
      initialLocation: '/siparis/${MockIds.order}/alindi',
      builder: (s) => M6bSiparisAlindiScreen(orderId: s.pathParameters['id']!),
      stubPaths: const ['/siparislerim', '/siparis/:id'],
    );
    expect(find.text('Siparişin alındı!'), findsOneWidget);
    expect(find.text('#GS-7K2M'), findsOneWidget);
    await tester.tap(find.text('Siparişi gör'));
    await settle(tester);
    expect(find.text('nav:/siparis/${MockIds.order}'), findsOneWidget);
    // Geri: uygulama kapanmaz, Siparişlerim'e dönülür.
    final handled = await tester.binding.handlePopRoute();
    await settle(tester);
    expect(handled, isTrue);
    expect(find.text('nav:/siparislerim'), findsOneWidget);
  });
}
