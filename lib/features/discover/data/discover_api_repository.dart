import 'package:dio/dio.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/config/env.dart';
import '../../../core/api/api_client.dart';
import '../../../core/models/domain.dart';
import 'discover_repository.dart';

/// Sözleşme §5 CATALOG (müşteri) uçları.
class ApiDiscoverRepository implements DiscoverRepository {
  ApiDiscoverRepository(this._api, {Dio? geocoder}) : _geoDio = geocoder;
  final ApiClient _api;
  Dio? _geoDio;

  // Ters coğrafi kodlama önbelleği: ~100 m içinde aynı yer adı (Nominatim'e tekrar gidilmez).
  LatLng? _placeAt;
  String? _place;
  Future<String?>? _placeInFlight;

  @override
  Future<List<FoodCategory>> categories() => _api.getList('/categories', FoodCategory.fromJson);

  @override
  Future<BusinessRules> businessRules() => _api.getData(AppEnv.businessRulesUrl, BusinessRules.fromJson);

  @override
  Future<ListingSearchResult> nearbyListings(NearbyQuery query) async =>
      ListingSearchResult.fromJson(await _api.getJson('/listings', query: query.toQuery()));

  @override
  Future<MapPinsResult> mapPins({
    required double lat,
    required double lng,
    double radiusKm = DiscoverFilters.defaultRadiusKm,
    DiscoverFilters filters = const DiscoverFilters(),
  }) async {
    final body = await _api.getJson(
      '/map/pins',
      query: {'lat': lat, 'lng': lng, 'radius_km': radiusKm, ...filters.filterQuery()},
    );
    return MapPinsResult.fromJson(body);
  }

  @override
  Future<ListingSearchResult> routeListings(RouteQuery query) async =>
      ListingSearchResult.fromJson(await _api.getJson('/listings/route', query: query.toQuery()));

  /// Ters coğrafi kodlama: OSM Nominatim (API anahtarsız). Hata/boşta null — ekran "Konum açık" gösterir.
  @override
  Future<String?> placeName(double lat, double lng) {
    final here = LatLng(lat, lng);
    final at = _placeAt;
    if (at != null && const Distance().as(LengthUnit.Meter, at, here) < 100) {
      return _placeInFlight ?? Future.value(_place);
    }
    _placeAt = here;
    _place = null;
    final f = _reverse(lat, lng).then((name) {
      _place = name;
      if (name == null) _placeAt = null; // başarısızsa sonraki seferde yeniden dene
      return name;
    });
    _placeInFlight = f.whenComplete(() => _placeInFlight = null);
    return _placeInFlight!;
  }

  Future<String?> _reverse(double lat, double lng) async {
    final dio = _geoDio ??= Dio(
      BaseOptions(
        connectTimeout: const Duration(seconds: 6),
        receiveTimeout: const Duration(seconds: 6),
        headers: const {'User-Agent': 'dev.onurdemir.gunsonu', 'Accept-Language': 'tr'},
      ),
    );
    try {
      final res = await dio.get<Object?>(
        '${AppEnv.nominatimBase}/reverse',
        queryParameters: {'format': 'jsonv2', 'lat': lat, 'lon': lng, 'zoom': 16},
      );
      final addr = asJsonOrNull(asJsonOrNull(res.data)?['address']);
      if (addr == null) return null;
      final district = addr['town'] ?? addr['city_district'] ?? addr['county'] ?? addr['city'];
      final hood = addr['suburb'] ?? addr['neighbourhood'] ?? addr['quarter'];
      final parts = [district, hood].whereType<String>().where((s) => s.isNotEmpty).toList();
      if (parts.isEmpty) return null;
      return parts.join(', ').replaceAll(' Mahallesi', '');
    } catch (_) {
      return null;
    }
  }
}
