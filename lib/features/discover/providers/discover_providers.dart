import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/api/api_client.dart';
import '../../../core/config/env.dart';
import '../../../core/models/domain.dart';
import '../../../core/utils/location_service.dart';
import '../../auth/providers/auth_providers.dart' show sessionProvider;
import '../data/discover_api_repository.dart';
import '../data/discover_mock_repository.dart';
import '../data/discover_repository.dart';

export '../data/discover_repository.dart';

final discoverRepositoryProvider = Provider<DiscoverRepository>(
  (ref) => AppEnv.useMock ? MockDiscoverRepository() : ApiDiscoverRepository(ref.read(apiClientProvider)),
);

/// Harita karoları açık mı (testte `false` ile override: ağ yok).
final discoverMapTilesProvider = Provider<bool>((ref) => true);

final categoriesProvider = FutureProvider<List<FoodCategory>>(
  (ref) => ref.read(discoverRepositoryProvider).categories(),
);

/// İş kuralları (komisyon %, iptal penceresi, en uzun teslim aralığı). Uygulama ömrünce bir kez çekilir.
final businessRulesProvider = FutureProvider<BusinessRules>(
  (ref) => ref.read(discoverRepositoryProvider).businessRules(),
);

/// Cihazın konumu (izin yoksa null). Testte override edilir.
final deviceOriginProvider = FutureProvider<LatLng?>((ref) async {
  final p = await ref.watch(currentPositionProvider.future);
  return p == null ? null : LatLng(p.latitude, p.longitude);
});

/// Konum başlığından elle seçilen Keşfet merkezi (Ev / İş / haritadan nokta). `null` → cihaz konumu.
/// Oturum değişince sıfırlanır.
class DiscoverCenterNotifier extends Notifier<RoutePoint?> {
  @override
  RoutePoint? build() {
    ref.watch(sessionProvider.select((s) => s?.user.id));
    return null;
  }

  void set(RoutePoint? p) => state = p;
}

final discoverCenterProvider = NotifierProvider<DiscoverCenterNotifier, RoutePoint?>(DiscoverCenterNotifier.new);

/// Keşfet'in merkezi: elle seçilen nokta, yoksa cihaz konumu (o da yoksa null → konumsuz mod).
/// Liste uzaklıkları ve harita buna göre hesaplanır. Testte override edilir.
final discoverOriginProvider = FutureProvider<LatLng?>((ref) async {
  final picked = ref.watch(discoverCenterProvider);
  if (picked != null) return picked.point;
  return ref.watch(deviceOriginProvider.future);
});

/// Konum satırındaki yer adı ("Avcılar, Cihangir").
final discoverPlaceNameProvider = FutureProvider.autoDispose<String?>((ref) async {
  final o = await ref.watch(discoverOriginProvider.future);
  if (o == null) return null;
  return ref.read(discoverRepositoryProvider).placeName(o.latitude, o.longitude);
});

/// Konumu yeniden al (konum satırı, "Konumuma dön").
void refreshDiscoverLocation(WidgetRef ref) {
  ref.invalidate(currentPositionProvider);
  ref.invalidate(discoverOriginProvider);
}

// ---------------- Süzgeçler (M1 + M2 ortak) ----------------

class DiscoverFiltersNotifier extends Notifier<DiscoverFilters> {
  @override
  DiscoverFilters build() {
    // Hesap değişince (çıkış, oturum düşmesi, başka hesapla giriş) arama ve süzgeçler sıfırlanır;
    // sekmeler arası gezinmede oturum aynı kaldığı için korunur.
    ref.watch(sessionProvider.select((s) => s?.user.id));
    return const DiscoverFilters();
  }

  void set(DiscoverFilters f) => state = f;
  void clear() => state = state.cleared();
  void setSort(String sort) => state = state.copyWith(sort: sort);
  void setSearch(String? q) => state = state.copyWith(search: () => (q == null || q.trim().isEmpty) ? null : q.trim());
  void toggleSurprise() => state = state.copyWith(type: () => state.type == 'surprise' ? null : 'surprise');
  void toggleContainer() => state = state.copyWith(containerDiscountOnly: !state.containerDiscountOnly);
}

final discoverFiltersProvider = NotifierProvider<DiscoverFiltersNotifier, DiscoverFilters>(DiscoverFiltersNotifier.new);

// ---------------- M2 Liste (sonsuz kaydırma) ----------------

class ListingFeed {
  const ListingFeed({
    required this.items,
    required this.page,
    required this.lastPage,
    required this.total,
    this.priceMin,
    this.priceMax,
    this.loadingMore = false,
  });

  final List<Listing> items;
  final int page;
  final int lastPage;
  final int total;
  final double? priceMin;
  final double? priceMax;
  final bool loadingMore;

  bool get hasMore => page < lastPage;

  ListingFeed copyWith({List<Listing>? items, int? page, int? lastPage, int? total, bool? loadingMore}) => ListingFeed(
    items: items ?? this.items,
    page: page ?? this.page,
    lastPage: lastPage ?? this.lastPage,
    total: total ?? this.total,
    priceMin: priceMin,
    priceMax: priceMax,
    loadingMore: loadingMore ?? this.loadingMore,
  );
}

class DiscoverListNotifier extends AsyncNotifier<ListingFeed> {
  static const perPage = 20;
  NearbyQuery? _query;

  @override
  Future<ListingFeed> build() async {
    final filters = ref.watch(discoverFiltersProvider);
    final origin = await ref.watch(discoverOriginProvider.future);
    final q = NearbyQuery(lat: origin?.latitude, lng: origin?.longitude, filters: filters, perPage: perPage);
    _query = q;
    final r = await ref.read(discoverRepositoryProvider).nearbyListings(q);
    return ListingFeed(
      items: r.page.items,
      page: r.page.currentPage,
      lastPage: r.page.lastPage,
      total: r.page.total,
      priceMin: r.priceMin,
      priceMax: r.priceMax,
    );
  }

  Future<void> loadMore() async {
    final cur = state.value;
    final q = _query;
    if (cur == null || q == null || !cur.hasMore || cur.loadingMore || state.isLoading) return;
    state = AsyncData(cur.copyWith(loadingMore: true));
    try {
      final r = await ref
          .read(discoverRepositoryProvider)
          .nearbyListings(
            NearbyQuery(lat: q.lat, lng: q.lng, filters: q.filters, page: cur.page + 1, perPage: perPage),
          );
      if (!ref.mounted || !identical(q, _query)) return; // ekran kapandı ya da süzgeç değişti
      state = AsyncData(
        cur.copyWith(
          items: [...cur.items, ...r.page.items],
          page: r.page.currentPage,
          lastPage: r.page.lastPage,
          total: r.page.total,
          loadingMore: false,
        ),
      );
    } catch (_) {
      if (ref.mounted) state = AsyncData(cur.copyWith(loadingMore: false));
    }
  }
}

final discoverListProvider = AsyncNotifierProvider.autoDispose<DiscoverListNotifier, ListingFeed>(
  DiscoverListNotifier.new,
);

/// Filtre sheet'inde "Uygula (18 ilan)" sayısı + fiyat aralığı: aynı uç `per_page=1`.
final filterPreviewProvider = FutureProvider.autoDispose.family<ListingSearchResult, DiscoverFilters>((ref, f) async {
  final origin = await ref.watch(discoverOriginProvider.future);
  return ref
      .read(discoverRepositoryProvider)
      .nearbyListings(NearbyQuery(lat: origin?.latitude, lng: origin?.longitude, filters: f, perPage: 1));
});

// ---------------- M1 Harita ----------------

/// Haritada en çok çizilen pin (en yakın N; 2000+ işletmede marker yükünü sınırlar).
const kMaxMapPins = 60;

/// "Bu bölgede ara" ile seçilen görünür alan: merkez + yarıçap (null → kullanıcı konumu ya da varsayılan merkez).
class MapSearchArea {
  const MapSearchArea(this.center, this.radiusKm);
  final LatLng center;
  final double radiusKm;
}

class MapSearchAreaNotifier extends Notifier<MapSearchArea?> {
  @override
  MapSearchArea? build() => null;
  void set(MapSearchArea? a) => state = a;
}

final mapSearchAreaProvider = NotifierProvider<MapSearchAreaNotifier, MapSearchArea?>(MapSearchAreaNotifier.new);

/// Pinler yalnız görünür alan (ya da seçili yarıçap) için çekilir; en yakın [kMaxMapPins] tanesi döner.
final mapPinsProvider = FutureProvider.autoDispose<MapPinsResult>((ref) async {
  final filters = ref.watch(discoverFiltersProvider);
  final area = ref.watch(mapSearchAreaProvider);
  final origin = await ref.watch(discoverOriginProvider.future);
  final c = area?.center ?? origin ?? const LatLng(kDefaultCenterLat, kDefaultCenterLng);
  final radius = area?.radiusKm ?? (origin == null ? DiscoverFilters.defaultRadiusKm : filters.radiusKm);
  final r = await ref
      .read(discoverRepositoryProvider)
      .mapPins(lat: c.latitude, lng: c.longitude, radiusKm: radius, filters: filters);
  if (r.pins.length <= kMaxMapPins) return r;
  const d = Distance();
  final sorted = [...r.pins]
    ..sort(
      (a, b) => d
          .as(LengthUnit.Meter, c, LatLng(a.branch.lat, a.branch.lng))
          .compareTo(d.as(LengthUnit.Meter, c, LatLng(b.branch.lat, b.branch.lng))),
    );
  return MapPinsResult(
    pins: sorted.take(kMaxMapPins).toList(),
    businessCount: r.businessCount,
    listingCount: r.listingCount,
  );
});

// ---------------- M3 Eve dönüş ----------------

enum RoutePointKind { current, home, work, map }

class RoutePoint {
  const RoutePoint({required this.kind, required this.title, this.subtitle, required this.point});
  final RoutePointKind kind;
  final String title; // "Şu anki konumum", "Ev", "İş", "Haritadan seçilen nokta"
  final String? subtitle;
  final LatLng point;

  /// Kartta görünen tek satır: "Ev · Denizköşkler, Gümüş Sk. 7".
  String get display => subtitle == null || kind == RoutePointKind.current ? title : '$title · $subtitle';
}

class RouteEndpoints {
  const RouteEndpoints({this.from, this.to});
  final RoutePoint? from;
  final RoutePoint? to;

  bool get complete => from != null && to != null;

  /// İki nokta 50 m'den yakın → "Başlangıç ve varış aynı olamaz."
  bool get same => complete && const Distance().as(LengthUnit.Meter, from!.point, to!.point) < 50;
}

class RouteEndpointsNotifier extends Notifier<RouteEndpoints> {
  @override
  RouteEndpoints build() => const RouteEndpoints();

  void setFrom(RoutePoint? p) => state = RouteEndpoints(from: p, to: state.to);
  void setTo(RoutePoint? p) => state = RouteEndpoints(from: state.from, to: p);
  void swap() => state = RouteEndpoints(from: state.to, to: state.from);
  void set(RoutePoint? from, RoutePoint? to) => state = RouteEndpoints(from: from, to: to);
  void reset() => state = const RouteEndpoints();
}

final routeEndpointsProvider = NotifierProvider<RouteEndpointsNotifier, RouteEndpoints>(RouteEndpointsNotifier.new);

/// M3 süzgeçleri (uzaklık alanı bu modda gizli; sıralama `route`).
class RouteFiltersNotifier extends Notifier<DiscoverFilters> {
  @override
  DiscoverFilters build() => const DiscoverFilters(sort: 'route');
  void set(DiscoverFilters f) => state = f;
}

final routeFiltersProvider = NotifierProvider<RouteFiltersNotifier, DiscoverFilters>(RouteFiltersNotifier.new);

/// Koridordaki ilanlar; nokta eksik ya da aynıysa null (ekran yönlendirme kartı gösterir).
/// Sonraki sayfalar [loadMore] ile eklenir (aynı anda tek istek).
class RouteListingsNotifier extends AsyncNotifier<ListingSearchResult?> {
  RouteQuery? _query;
  bool _loadingMore = false;

  @override
  Future<ListingSearchResult?> build() {
    final e = ref.watch(routeEndpointsProvider);
    final filters = ref.watch(routeFiltersProvider);
    if (!e.complete || e.same) {
      _query = null;
      return Future.value();
    }
    final q = _query = RouteQuery(
      fromLat: e.from!.point.latitude,
      fromLng: e.from!.point.longitude,
      toLat: e.to!.point.latitude,
      toLng: e.to!.point.longitude,
      filters: filters,
    );
    return ref.read(discoverRepositoryProvider).routeListings(q);
  }

  Future<void> loadMore() async {
    final cur = state.value;
    final q = _query;
    if (cur == null || q == null || !cur.page.hasMore || _loadingMore || state.isLoading) return;
    _loadingMore = true;
    try {
      final r = await ref
          .read(discoverRepositoryProvider)
          .routeListings(
            RouteQuery(
              fromLat: q.fromLat,
              fromLng: q.fromLng,
              toLat: q.toLat,
              toLng: q.toLng,
              corridorM: q.corridorM,
              filters: q.filters,
              page: cur.page.currentPage + 1,
              perPage: q.perPage,
            ),
          );
      if (!ref.mounted || !identical(q, _query)) return; // ekran kapandı ya da rota/süzgeç değişti
      state = AsyncData(
        ListingSearchResult(
          page: Paginated(
            items: [...cur.page.items, ...r.page.items],
            currentPage: r.page.currentPage,
            lastPage: r.page.lastPage,
            perPage: r.page.perPage,
            total: r.page.total,
          ),
          priceMin: cur.priceMin,
          priceMax: cur.priceMax,
        ),
      );
    } catch (_) {
      // Sonraki sayfa alınamadı: eldeki liste kalır, kaydırınca yeniden denenir.
    } finally {
      _loadingMore = false;
    }
  }
}

final routeListingsProvider = AsyncNotifierProvider.autoDispose<RouteListingsNotifier, ListingSearchResult?>(
  RouteListingsNotifier.new,
);
