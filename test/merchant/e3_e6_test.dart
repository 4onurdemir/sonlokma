import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gunsonu/core/models/domain.dart';
import 'package:gunsonu/core/router/routes.dart';
import 'package:gunsonu/features/merchant/providers/merchant_providers.dart';
import 'package:gunsonu/features/merchant/presentation/screens/e3_ana_sayfa_screen.dart';
import 'package:gunsonu/features/merchant/presentation/screens/e9_isletmem_screen.dart';

import 'merchant_test_helpers.dart';

void main() {
  setUp(merchantTestSetUp);

  testWidgets('E3: özet + bekleyen teslim → Teslim et E5 kod girişine gider', (tester) async {
    await pumpMerchant(tester, AppRoutes.merchantHome);
    expect(find.text('BUGÜNKÜ KAZANÇ (NET)'), findsOneWidget);
    expect(find.text('Bekleyen teslimler'), findsOneWidget);
    expect(find.text('Bugünkü ilanlar'), findsOneWidget);
    expect(find.textContaining('Elif Y.'), findsOneWidget);

    await tester.tap(find.text('Teslim et').first);
    await tester.pumpAndSettle();
    expect(find.text('Müşterinin uygulamasındaki 4 haneli kodu gir.'), findsOneWidget);
    expect(find.textContaining('#GS-7K2M'), findsOneWidget);
  });

  testWidgets('E3: tükenen ilanda "X/Y satıldı" özetteki committed/total ile yazılır (3/3, 2/2 değil)', (tester) async {
    await pumpMerchant(
      tester,
      AppRoutes.merchantHome,
      overrides: [merchantSummaryProvider.overrideWith((ref) => _soldOutSummary())],
    );
    expect(find.textContaining('3/3 satıldı', findRichText: true), findsOneWidget);
    expect(find.textContaining('2/2 satıldı', findRichText: true), findsNothing);
  });

  test('MerchantSummary: total_stock + committed_quantity okunur; yoksa todaySold boş (eski hesap)', () {
    Map<String, dynamic> row(Map<String, dynamic> extra) => {
      'id': 'L1',
      'title': 'Poğaça',
      'price': 50,
      'stock': 0,
      'sold_count': 2,
      'pickup_start': '2026-11-28T18:00:00+03:00',
      'pickup_end': '2026-11-28T20:00:00+03:00',
      'type': {'value': 'product', 'label': 'Ürün'},
      'status': {'value': 'sold_out', 'label': 'Tükendi'},
      ...extra,
    };
    final fresh = MerchantSummary.fromJson({
      'today_listings': [
        row({'total_stock': 3, 'committed_quantity': 3}),
      ],
    });
    expect(fresh.todayListings.single.id, 'L1');
    expect(fresh.todaySold['L1'], (3, 3));

    final legacy = MerchantSummary.fromJson({
      'today_listings': [row({})],
    });
    expect(legacy.todayListings.single.soldCount, 2);
    expect(legacy.todaySold, isEmpty);
  });

  testWidgets('E3: sağ üstteki avatara dokununca İşletmem sekmesi açılır', (tester) async {
    await pumpMerchant(tester, AppRoutes.merchantHome);
    expect(find.byWidgetPredicate((w) => w is Semantics && w.properties.label == 'İşletmem'), findsOneWidget);
    expect(tester.getSize(find.byKey(const Key('e3-avatar'))).shortestSide, greaterThanOrEqualTo(44));

    await tester.tap(find.byKey(const Key('e3-avatar')));
    await tester.pumpAndSettle();
    expect(find.byType(E9IsletmemScreen), findsOneWidget);
    expect(find.byType(E3AnaSayfaScreen), findsNothing);
  });

  testWidgets('E3.a: sekmeler + boş olmayan liste, Geçmiş sekmesine geçiş', (tester) async {
    await pumpMerchant(tester, AppRoutes.merchantListings);
    expect(find.text('İlanlarım'), findsOneWidget);
    expect(find.text('Yayında'), findsWidgets);
    await tester.tap(find.text('Geçmiş'));
    await tester.pumpAndSettle();
    expect(find.text('Sürpriz pastane kutusu'), findsOneWidget);
  });

  testWidgets('E3.a: Geçmiş boşsa "Geçmiş ilan yok." yazar, İlan oluştur çıkmaz', (tester) async {
    await pumpMerchant(
      tester,
      AppRoutes.merchantListings,
      overrides: [merchantListingsProvider.overrideWith2(_EmptyListingsPager.new)],
    );
    expect(find.text('Henüz ilanın yok.'), findsOneWidget);
    expect(find.text('İlan oluştur'), findsOneWidget);
    await tester.tap(find.text('Geçmiş'));
    await tester.pumpAndSettle();
    expect(find.text('Geçmiş ilan yok.'), findsOneWidget);
    expect(find.text('İlan oluştur'), findsNothing);
  });

  testWidgets('E6: Bekleyen sekmesi, Tümü aralığı, Teslim edilen sekmesine geçiş', (tester) async {
    await pumpMerchant(tester, AppRoutes.merchantOrders);
    expect(find.text('Siparişler'), findsOneWidget);
    expect(find.text('Elif Y.'), findsOneWidget);
    await tester.tap(find.text('Tümü'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Teslim edilen'));
    await tester.pumpAndSettle();
    expect(find.text('Burak T.'), findsOneWidget);
    expect(find.text('Puanla'), findsOneWidget);
  });

  testWidgets('E6.a: detay + tutar kırılımı, teslim edilmiş siparişte puanla → E7 → gönder', (tester) async {
    await pumpMerchant(tester, AppRoutes.merchantOrder('01MOCKORDER000000000000M04'));
    expect(find.text('Sipariş #GS-2TQB'), findsOneWidget);
    expect(find.text('Serbest bırakıldı'), findsOneWidget);
    await tester.tap(find.text('Müşteriyi puanla'));
    await tester.pumpAndSettle();
    expect(find.text('Müşteri nasıldı?'), findsOneWidget);

    await tester.tap(find.text('Gönder'));
    await tester.pumpAndSettle();
    expect(find.text('Puan vermek için yıldızlara dokun.'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('star-4')));
    await tester.pump();
    await tester.tap(find.text('Gönder'));
    await tester.pumpAndSettle();
    expect(find.text('Müşteri nasıldı?'), findsNothing);
    expect(find.text('Verdiğin puan'), findsOneWidget);
  });
}

/// Bugünkü tek ilan tükenmiş: 3 adet kondu, 2'si teslim edildi (`sold_count`), 1'i teslim bekliyor.
/// 'active' ilan listesinde yer almaz; sayı yalnız özetten gelebilir.
MerchantSummary _soldOutSummary() {
  final now = DateTime.now();
  final listing = Listing(
    id: 'SOLDOUT1',
    type: const LabeledValue('product', 'Ürün'),
    title: 'Poğaça',
    price: 50,
    stock: 0,
    soldCount: 2,
    pickupStart: now,
    pickupEnd: now.add(const Duration(hours: 2)),
    status: const LabeledValue('sold_out', 'Tükendi'),
    isPurchasable: false,
  );
  return MerchantSummary(
    date: now,
    soldCount: 3,
    totalCount: 3,
    todayListings: [listing],
    todaySold: const {'SOLDOUT1': (3, 3)},
  );
}

class _EmptyListingsPager extends MerchantListingsPager {
  _EmptyListingsPager(super.status);

  @override
  Future<CountedPage<MerchantListing>> fetch(int page) async => CountedPage(
    page: Paginated.slice(const <MerchantListing>[], page: page),
    counts: const {'active': 0, 'past': 0},
  );
}
