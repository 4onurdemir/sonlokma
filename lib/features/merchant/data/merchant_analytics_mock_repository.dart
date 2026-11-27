import '../../../core/models/domain.dart';
import 'merchant_analytics_repository.dart';

class MockMerchantAnalyticsRepository implements MerchantAnalyticsRepository {
  MockMerchantAnalyticsRepository({this.delay = const Duration(milliseconds: 400)});
  final Duration delay;

  @override
  Future<MerchantAnalytics> analytics(MerchantPeriod period) async {
    await Future<void>.delayed(delay);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final List<DailySales> daily;
    switch (period) {
      case MerchantPeriod.week:
        const q = [6, 9, 7, 11, 14, 10, 7];
        final monday = today.subtract(Duration(days: today.weekday - 1));
        daily = [
          for (var i = 0; i < 7; i++)
            DailySales(
              date: monday.add(Duration(days: i)),
              quantity: q[i],
            ),
        ];
      case MerchantPeriod.month:
        daily = [
          for (var d = 1; d <= today.day; d++)
            DailySales(date: DateTime(now.year, now.month, d), quantity: 4 + (d * 7) % 9),
        ];
      case MerchantPeriod.year:
        daily = [
          for (var m = 1; m <= now.month; m++)
            for (var d = 1; d <= 28; d += 3) DailySales(date: DateTime(now.year, m, d), quantity: 3 + (m * d) % 6),
        ];
    }
    final sales = daily.fold<int>(0, (s, d) => s + d.quantity);
    final gross = sales * 115.625;
    final commission = (gross * 0.12 * 100).roundToDouble() / 100;
    return MerchantAnalytics(
      period: LabeledValue(period.value, period.label),
      from: daily.isEmpty ? today : daily.first.date,
      salesCount: sales,
      ordersCount: sales - 4,
      gross: gross.roundToDouble(),
      commission: commission.roundToDouble(),
      net: (gross - commission).roundToDouble(),
      savedKg: (sales * 0.9).roundToDouble(),
      rating: const Rating(average: 4.8, count: 48),
      topProductTitle: 'Cheesecake dilim',
      topProductQuantity: (sales / 3).round(),
      daily: daily,
      busiestHour: '20:00–21:00',
      noShowCount: 2,
      noShowRate: 3,
    );
  }
}
