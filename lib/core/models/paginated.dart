/// Sayfalı liste: `{"data": [...], "meta": {"current_page", "last_page", "per_page", "total"}}`.
class Paginated<T> {
  const Paginated({required this.items, this.currentPage = 1, this.lastPage = 1, this.perPage = 20, this.total = 0});

  final List<T> items;
  final int currentPage;
  final int lastPage;
  final int perPage;
  final int total;

  bool get hasMore => currentPage < lastPage;

  factory Paginated.fromJson(Map<String, dynamic> json, T Function(Map<String, dynamic>) fromJson) {
    final data = (json['data'] as List? ?? const []).cast<Map<String, dynamic>>();
    final meta = (json['meta'] as Map?)?.cast<String, dynamic>() ?? const {};
    return Paginated(
      items: data.map(fromJson).toList(),
      currentPage: (meta['current_page'] as num?)?.toInt() ?? 1,
      lastPage: (meta['last_page'] as num?)?.toInt() ?? 1,
      perPage: (meta['per_page'] as num?)?.toInt() ?? data.length,
      total: (meta['total'] as num?)?.toInt() ?? data.length,
    );
  }

  /// Mock'lar için: tam listeyi sayfaya böl.
  factory Paginated.slice(List<T> all, {int page = 1, int perPage = 20}) {
    final start = (page - 1) * perPage;
    final last = all.isEmpty ? 1 : (all.length / perPage).ceil();
    return Paginated(
      items: start >= all.length ? <T>[] : all.sublist(start, (start + perPage).clamp(0, all.length)),
      currentPage: page,
      lastPage: last,
      perPage: perPage,
      total: all.length,
    );
  }
}
