import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gunsonu/core/models/domain.dart';
import 'package:gunsonu/core/theme/app_theme.dart';
import 'package:gunsonu/features/merchant/data/merchant_analytics_mock_repository.dart';
import 'package:gunsonu/features/merchant/presentation/screens/e8_analitik_screen.dart';
import 'package:gunsonu/features/merchant/providers/merchant_analytics_providers.dart';

class _EmptyRepo implements MerchantAnalyticsRepository {
  @override
  Future<MerchantAnalytics> analytics(MerchantPeriod period) async =>
      MerchantAnalytics(period: LabeledValue(period.value, period.label));
}

Future<void> _pump(WidgetTester tester, MerchantAnalyticsRepository repo) async {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 2.5;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [merchantAnalyticsRepositoryProvider.overrideWithValue(repo)],
      child: MaterialApp(
        theme: AppTheme.light(),
        locale: const Locale('tr', 'TR'),
        supportedLocales: const [Locale('tr', 'TR')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: const E8AnalitikScreen(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  test('sözleşme JSON\'u çözülür (para int/double karışık)', () {
    final a = MerchantAnalytics.fromJson({
      'period': {'value': 'week', 'label': 'Bu hafta'},
      'sales_count': 42,
      'orders_count': 38,
      'gross': 4200,
      'commission': 504.0,
      'net': 3696.0,
      'saved_kg': 31.5,
      'rating': {'average': 4.6, 'count': 12},
      'top_product': {'title': 'Poğaça (6 adet)', 'quantity': 14},
      'daily': [
        {'date': '2026-11-27', 'quantity': 9},
      ],
      'busiest_hour': '20:00–21:00',
      'no_show': {'count': 2, 'rate': 5},
    });
    expect(a.gross, 4200.0);
    expect(a.commissionPercent, 12);
    expect(a.topProductTitle, 'Poğaça (6 adet)');
    expect(a.daily.single.quantity, 9);
    expect(a.noShowRate, 5);
  });

  testWidgets('E8 açılır: 6 sayı kartı + grafik + not', (tester) async {
    await _pump(tester, MockMerchantAnalyticsRepository(delay: Duration.zero));
    expect(find.text('Analitik'), findsOneWidget);
    expect(find.text('Satış adedi'), findsOneWidget);
    expect(find.text('64'), findsWidgets); // 6+9+7+11+14+10+7
    expect(find.text('Ödenen komisyon (%12)'), findsOneWidget);
    expect(find.text('Cheesecake dilim'), findsOneWidget);
    expect(find.text('Günlere göre satış'), findsOneWidget);
    expect(find.text('Cum'), findsOneWidget);
    expect(find.text('Kurtarılan kg, ürün kategorisine göre tahmini ağırlıktır.'), findsOneWidget);
  });

  testWidgets('E8 "Bu yıl" dönemi grafiği aylara çevirir', (tester) async {
    await _pump(tester, MockMerchantAnalyticsRepository(delay: Duration.zero));
    await tester.tap(find.text('Bu yıl'));
    await tester.pumpAndSettle();
    expect(find.text('Aylara göre satış'), findsOneWidget);
    expect(find.text('Oca'), findsOneWidget);
  });

  testWidgets('E8 satış yoksa boş durum', (tester) async {
    await _pump(tester, _EmptyRepo());
    expect(find.text('Bu dönemde satış yok.'), findsOneWidget);
  });
}
