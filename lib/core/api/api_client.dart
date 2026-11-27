import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/auth/providers/auth_providers.dart';
import '../config/env.dart';
import '../models/domain.dart';
import 'api_exception.dart';
import 'auth_interceptor.dart';
import 'token_storage.dart';

export 'api_exception.dart';
export 'token_storage.dart';

final tokenStorageProvider = Provider<TokenStorage>((ref) => TokenStorage());

final dioProvider = Provider<Dio>((ref) {
  final dio = Dio(
    BaseOptions(
      baseUrl: AppEnv.apiBase,
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 20),
      sendTimeout: const Duration(seconds: 30),
      headers: const {'Accept': 'application/json', 'Accept-Language': 'tr'},
    ),
  );
  dio.interceptors.add(
    AuthInterceptor(
      storage: ref.read(tokenStorageProvider),
      // Çalışma anında okunur (sağlayıcı kurulumunda döngü yok).
      onUnauthorized: () => ref.read(authControllerProvider.notifier).handleUnauthorized(),
      onBlocked: (e) => ref.read(authControllerProvider.notifier).handleBlocked(e),
    ),
  );
  if (kDebugMode) {
    dio.interceptors.add(LogInterceptor(requestBody: true, responseBody: false, logPrint: (o) => debugPrint('$o')));
  }
  return dio;
});

final apiClientProvider = Provider<ApiClient>((ref) => ApiClient(ref.read(dioProvider)));

/// Dio üstünde ince katman: her hata [ApiException] olarak fırlar, yanıt şekli sözleşmeye göre açılır.
///
/// - `getData` → `{"data": {...}}` içindeki nesne
/// - `getList` → `{"data": [...]}` (sayfasız)
/// - `getPage` → sayfalı liste ([Paginated])
/// - `getJson`/`postJson` → gövdenin kendisi (sarmalanmamış uçlar: auth, mesaj dönen uçlar)
class ApiClient {
  ApiClient(this.dio);
  final Dio dio;

  Future<Json> getJson(String path, {Map<String, dynamic>? query}) =>
      _json(() => dio.get<Object?>(path, queryParameters: _clean(query)));

  Future<Json> postJson(String path, {Object? body, Map<String, dynamic>? query}) =>
      _json(() => dio.post<Object?>(path, data: body, queryParameters: _clean(query)));

  Future<Json> putJson(String path, {Object? body}) => _json(() => dio.put<Object?>(path, data: body));

  Future<Json> patchJson(String path, {Object? body}) => _json(() => dio.patch<Object?>(path, data: body));

  Future<Json> deleteJson(String path, {Object? body}) => _json(() => dio.delete<Object?>(path, data: body));

  /// `multipart/form-data` yükleme (fotoğraf, levha).
  Future<Json> postMultipart(String path, FormData form) => _json(() => dio.post<Object?>(path, data: form));

  Future<T> getData<T>(String path, T Function(Json) fromJson, {Map<String, dynamic>? query}) async {
    final body = await getJson(path, query: query);
    return fromJson(_unwrap(body));
  }

  Future<List<T>> getList<T>(String path, T Function(Json) fromJson, {Map<String, dynamic>? query}) async {
    final body = await getJson(path, query: query);
    return asJsonList(body['data']).map(fromJson).toList();
  }

  Future<Paginated<T>> getPage<T>(
    String path,
    T Function(Json) fromJson, {
    int page = 1,
    int perPage = 20,
    Map<String, dynamic>? query,
  }) async {
    final body = await getJson(path, query: {...?query, 'page': page, 'per_page': perPage});
    return Paginated.fromJson(body, fromJson);
  }

  /// `{"data": {...}}` → iç nesne; sarmalanmamışsa gövdenin kendisi.
  static Json _unwrap(Json body) => asJsonOrNull(body['data']) ?? body;

  static Map<String, dynamic>? _clean(Map<String, dynamic>? q) =>
      q == null ? null : (Map.of(q)..removeWhere((_, v) => v == null));

  Future<Json> _json(Future<Response<Object?>> Function() call) async {
    try {
      final res = await call();
      final data = res.data;
      if (data is Map) return data.cast<String, dynamic>();
      return <String, dynamic>{'data': data};
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }
}
