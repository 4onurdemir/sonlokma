import '../../../core/mock/mock_data.dart';
import '../../../core/models/domain.dart';
import 'showcase_repository.dart';

class MockShowcaseRepository implements ShowcaseRepository {
  MockShowcaseRepository({this.delay = const Duration(milliseconds: 400)});
  final Duration delay;

  static const _rows = [
    (MockIds.business, 'Lale Pastanesi', 'Avcılar', 4.9, 48),
    ('01MOCKBUSINESS000000000003', 'Hacı Usta Lokantası', 'Avcılar', 4.8, 61),
    ('01MOCKBUSINESS000000000002', 'Firuzköy Fırını', 'Avcılar', 4.7, 35),
    ('01MOCKBUSINESS000000000004', 'Kampüs Kahve Evi', 'Avcılar', 4.6, 22),
    ('01MOCKBUSINESS000000000005', 'Gülbahar Börek', 'Küçükçekmece', 4.5, 17),
    ('01MOCKBUSINESS000000000006', 'Ambarlı Kahvaltı Evi', 'Avcılar', 4.5, 12),
  ];

  @override
  Future<Showcase> showcase(ShowcasePeriod period) async {
    await Future<void>.delayed(delay);
    // Dönem büyüdükçe değerlendirme sayısı artar; haftalıkta son iki esnaf eşiğin altında kalır.
    final factor = switch (period) {
      ShowcasePeriod.week => 1,
      ShowcasePeriod.month => 3,
      ShowcasePeriod.year => 20,
    };
    // Aylıkta ilk iki sıra yer değiştirir (sekme değişince liste farkı görünsün).
    final rows = period == ShowcasePeriod.month ? [_rows[1], _rows[0], ..._rows.skip(2)] : _rows;
    return Showcase(
      entries: [
        for (var i = 0; i < rows.length; i++)
          ShowcaseEntry(
            rank: i + 1,
            id: rows[i].$1,
            displayName: rows[i].$2,
            district: rows[i].$3,
            rating: Rating(average: i < 2 ? 4.9 - i * 0.1 : rows[i].$4, count: rows[i].$5 * factor),
          ),
      ],
    );
  }
}
