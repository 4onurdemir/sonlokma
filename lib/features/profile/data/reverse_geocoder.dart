import 'package:dio/dio.dart';

import '../../../core/config/env.dart';

/// Haritadan seçilen noktanın adres özeti (M11.b). Başarısızsa `null`; ekran koordinatla devam eder.
abstract interface class ReverseGeocoder {
  /// [cancelToken] ekran kapanınca ya da yeni nokta seçilince bekleyen isteği iptal eder.
  Future<String?> lookup(double lat, double lng, {CancelToken? cancelToken});
}

/// OSM Nominatim (API anahtarı yok; kullanım koşulu gereği User-Agent gönderilir).
class NominatimReverseGeocoder implements ReverseGeocoder {
  NominatimReverseGeocoder([Dio? dio])
    : _dio =
          dio ??
          Dio(
            BaseOptions(
              baseUrl: AppEnv.nominatimBase,
              connectTimeout: const Duration(seconds: 6),
              receiveTimeout: const Duration(seconds: 8),
              headers: const {'User-Agent': 'dev.onurdemir.gunsonu', 'Accept-Language': 'tr'},
            ),
          );
  final Dio _dio;

  @override
  Future<String?> lookup(double lat, double lng, {CancelToken? cancelToken}) async {
    try {
      final res = await _dio.get<Map<String, dynamic>>(
        '/reverse',
        queryParameters: {'format': 'jsonv2', 'lat': lat, 'lon': lng, 'zoom': 18, 'addressdetails': 1},
        cancelToken: cancelToken,
      );
      final data = res.data;
      if (data == null) return null;
      final a = (data['address'] as Map?)?.cast<String, dynamic>() ?? const {};
      final parts = <String>[
        ?_s(a['suburb'] ?? a['neighbourhood'] ?? a['quarter']),
        ?_join(_s(a['road']), _s(a['house_number'])),
        ?_s(a['town'] ?? a['city_district'] ?? a['county']),
      ];
      if (parts.isNotEmpty) return parts.join(', ');
      return _s(data['display_name']);
    } catch (_) {
      return null;
    }
  }

  static String? _s(Object? v) => v == null || '$v'.trim().isEmpty ? null : '$v'.trim();
  static String? _join(String? road, String? no) => road == null ? null : (no == null ? road : '$road No: $no');
}
