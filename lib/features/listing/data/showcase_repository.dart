import '../../../core/models/domain.dart';

/// M10 dönemi: son 7 / 30 / 365 gün.
enum ShowcasePeriod {
  week('week', 'Haftalık'),
  month('month', 'Aylık'),
  year('year', 'Yıllık');

  const ShowcasePeriod(this.value, this.label);
  final String value;
  final String label;
}

/// Vitrin satırı (`GET /showcase` → data[]).
class ShowcaseEntry {
  const ShowcaseEntry({
    required this.rank,
    required this.id,
    required this.displayName,
    this.logoUrl,
    this.district,
    required this.rating,
  });

  final int rank;
  final String id; // işletme id → M5
  final String displayName;
  final String? logoUrl;
  final String? district;
  final Rating rating;

  factory ShowcaseEntry.fromJson(Json j) => ShowcaseEntry(
    rank: asInt(j['rank']),
    id: '${j['id']}',
    displayName: '${j['display_name'] ?? ''}',
    logoUrl: j['logo_url'] as String?,
    district: j['district'] as String?,
    rating: Rating.fromJson(asJsonOrNull(j['rating']) ?? const {}),
  );
}

class Showcase {
  const Showcase({required this.entries, this.minRatings = 5});
  final List<ShowcaseEntry> entries;
  final int minRatings;

  factory Showcase.fromJson(Json body) => Showcase(
    entries: asJsonList(body['data']).map(ShowcaseEntry.fromJson).toList()..sort((a, b) => a.rank.compareTo(b.rank)),
    minRatings: asInt(asJsonOrNull(body['meta'])?['min_ratings'], 5),
  );
}

/// Vitrin (M10). Sözleşme: `GET /showcase?period=week|month|year`.
abstract interface class ShowcaseRepository {
  Future<Showcase> showcase(ShowcasePeriod period);
}
