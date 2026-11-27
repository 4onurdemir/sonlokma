import '../../../core/models/domain.dart';

/// `GET /me/savings` dönem toplamı (yalnız teslim alınan siparişler).
class SavingsTotals {
  const SavingsTotals({
    this.savedAmount = 0,
    this.savedKg = 0,
    this.containers = 0,
    this.ordersCount = 0,
    this.totalSpent = 0,
  });

  final double savedAmount;
  final double savedKg;
  final int containers;
  final int ordersCount;
  final double totalSpent;

  bool get isEmpty => ordersCount == 0;

  factory SavingsTotals.fromJson(Json? j) => j == null
      ? const SavingsTotals()
      : SavingsTotals(
          savedAmount: asDouble(j['saved_amount']),
          savedKg: asDouble(j['saved_kg']),
          containers: asInt(j['containers']),
          ordersCount: asInt(j['orders_count']),
          totalSpent: asDouble(j['total_spent']),
        );
}

/// M11 tasarruf sayacı: bu ay + tüm zamanlar.
class Savings {
  const Savings({required this.month, required this.allTime});
  final SavingsTotals month;
  final SavingsTotals allTime;

  factory Savings.fromJson(Json j) => Savings(
    month: SavingsTotals.fromJson(asJsonOrNull(j['month'])),
    allTime: SavingsTotals.fromJson(asJsonOrNull(j['all_time'])),
  );
}

/// M11.c dönemi: `month | 3months | year | all`.
enum AnalyticsPeriod {
  month('month', 'Bu ay'),
  threeMonths('3months', 'Son 3 ay'),
  year('year', 'Bu yıl'),
  all('all', 'Tüm zamanlar');

  const AnalyticsPeriod(this.value, this.label);
  final String value;
  final String label;
}

class MonthlySaving {
  const MonthlySaving({required this.month, required this.savedAmount, this.savedKg = 0});
  final String month; // 2026-11
  final double savedAmount;
  final double savedKg;

  factory MonthlySaving.fromJson(Json j) =>
      MonthlySaving(month: '${j['month']}', savedAmount: asDouble(j['saved_amount']), savedKg: asDouble(j['saved_kg']));
}

class TopCategory {
  const TopCategory({required this.name, required this.count, required this.percent});
  final String name;
  final int count;
  final int percent;

  factory TopCategory.fromJson(Json j) =>
      TopCategory(name: '${j['name'] ?? ''}', count: asInt(j['count']), percent: asInt(j['percent']));
}

class TopBusiness {
  const TopBusiness({required this.business, required this.count});
  final Business business;
  final int count;
}

/// `GET /me/analytics`.
class MyAnalytics {
  const MyAnalytics({
    required this.period,
    this.from,
    required this.totals,
    this.monthly = const [],
    this.topCategories = const [],
    this.topBusinesses = const [],
  });

  final LabeledValue period;
  final DateTime? from;
  final SavingsTotals totals;
  final List<MonthlySaving> monthly;
  final List<TopCategory> topCategories;
  final List<TopBusiness> topBusinesses;

  factory MyAnalytics.fromJson(Json j) => MyAnalytics(
    period: LabeledValue.fromJson(j['period']),
    from: asDateOrNull(j['from']),
    totals: SavingsTotals.fromJson(asJsonOrNull(j['totals'])),
    monthly: asJsonList(j['monthly']).map(MonthlySaving.fromJson).toList(),
    topCategories: asJsonList(j['top_categories']).map(TopCategory.fromJson).toList(),
    topBusinesses: [
      for (final row in asJsonList(j['top_businesses']))
        if (asJsonOrNull(row['business']) != null)
          TopBusiness(business: Business.fromJson(asJsonOrNull(row['business'])!), count: asInt(row['count'])),
    ],
  );
}

/// Adres ekleme/düzenleme gövdesi (POST/PATCH `/addresses`).
class AddressInput {
  const AddressInput({required this.label, required this.lat, required this.lng, this.title, this.addressText});
  final String label; // home | work | other
  final double lat;
  final double lng;
  final String? title;
  final String? addressText;

  Json toJson() => {
    'label': label,
    'lat': lat,
    'lng': lng,
    if (title != null && title!.isNotEmpty) 'title': title,
    'address_text': addressText,
  };
}

/// Adres türü etiketleri (sözlük §2).
abstract final class AddressLabels {
  static const home = 'home';
  static const work = 'work';
  static const other = 'other';

  static String name(String value) => switch (value) {
    home => 'Ev',
    work => 'İş',
    _ => 'Diğer',
  };
}
