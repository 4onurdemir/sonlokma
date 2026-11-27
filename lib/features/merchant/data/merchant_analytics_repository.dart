import '../../../core/models/domain.dart';

/// E8 dönemi.
enum MerchantPeriod {
  week('week', 'Bu hafta'),
  month('month', 'Bu ay'),
  year('year', 'Bu yıl');

  const MerchantPeriod(this.value, this.label);
  final String value;
  final String label;
}

class DailySales {
  const DailySales({required this.date, required this.quantity});
  final DateTime date;
  final int quantity;

  factory DailySales.fromJson(Json j) => DailySales(date: asDate(j['date']), quantity: asInt(j['quantity']));
}

/// `GET /merchant/analytics`.
class MerchantAnalytics {
  const MerchantAnalytics({
    required this.period,
    this.from,
    this.salesCount = 0,
    this.ordersCount = 0,
    this.gross = 0,
    this.commission = 0,
    this.net = 0,
    this.savedKg = 0,
    this.rating,
    this.topProductTitle,
    this.topProductQuantity = 0,
    this.daily = const [],
    this.busiestHour,
    this.noShowCount = 0,
    this.noShowRate = 0,
  });

  final LabeledValue period;
  final DateTime? from;
  final int salesCount;
  final int ordersCount;
  final double gross;
  final double commission;
  final double net;
  final double savedKg;
  final Rating? rating;
  final String? topProductTitle;
  final int topProductQuantity;
  final List<DailySales> daily;
  final String? busiestHour;
  final int noShowCount;
  final int noShowRate;

  bool get isEmpty => salesCount == 0 && ordersCount == 0;

  /// Gerçekleşen komisyon yüzdesi (sözleşmede ayrı alan yok; brütten türetilir). Satış yoksa `null`.
  int? get commissionPercent => gross > 0 ? (commission / gross * 100).round() : null;

  factory MerchantAnalytics.fromJson(Json j) {
    final top = asJsonOrNull(j['top_product']);
    final noShow = asJsonOrNull(j['no_show']);
    final rating = asJsonOrNull(j['rating']);
    return MerchantAnalytics(
      period: LabeledValue.fromJson(j['period']),
      from: asDateOrNull(j['from']),
      salesCount: asInt(j['sales_count']),
      ordersCount: asInt(j['orders_count']),
      gross: asDouble(j['gross']),
      commission: asDouble(j['commission']),
      net: asDouble(j['net']),
      savedKg: asDouble(j['saved_kg']),
      rating: rating == null ? null : Rating.fromJson(rating),
      topProductTitle: top?['title'] as String?,
      topProductQuantity: asInt(top?['quantity']),
      daily: asJsonList(j['daily']).map(DailySales.fromJson).toList(),
      busiestHour: j['busiest_hour'] as String?,
      noShowCount: asInt(noShow?['count']),
      noShowRate: asInt(noShow?['rate']),
    );
  }
}

/// Esnaf analitiği (E8). Sözleşme: `GET /merchant/analytics?period=week|month|year`.
abstract interface class MerchantAnalyticsRepository {
  Future<MerchantAnalytics> analytics(MerchantPeriod period);
}
