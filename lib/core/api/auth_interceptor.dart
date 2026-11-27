import 'package:dio/dio.dart';

import 'api_exception.dart';
import 'token_storage.dart';

/// Her isteğe `Authorization: Bearer <token>` ekler; hataları [ApiException]'a çevirir.
/// Token'lı istekte 401 → [onUnauthorized] (çıkışa yönlendirme), askı/engel 403 → [onBlocked] (O6).
class AuthInterceptor extends Interceptor {
  AuthInterceptor({required this.storage, required this.onUnauthorized, required this.onBlocked});

  final TokenStorage storage;
  final void Function() onUnauthorized;
  final void Function(ApiException error) onBlocked;

  @override
  Future<void> onRequest(RequestOptions options, RequestInterceptorHandler handler) async {
    final token = storage.token ?? await storage.read();
    if (token != null && token.isNotEmpty) {
      options.headers['Authorization'] = 'Bearer $token';
    }
    handler.next(options);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    final apiError = ApiException.fromDio(err);
    final hadToken = err.requestOptions.headers.containsKey('Authorization');

    if (apiError.isUnauthenticated && hadToken) {
      onUnauthorized();
    } else if (apiError.isBlocked && hadToken) {
      onBlocked(apiError);
    }
    handler.next(err.copyWith(error: apiError));
  }
}
