import 'package:dio/dio.dart';

/// Sözleşme §1 hata şekli: `{"message": "...", "code": "...", "errors": {...}?, ...ek alanlar}`.
/// `message` her zaman kullanıcıya gösterilebilir Türkçe metindir.
class ApiException implements Exception {
  const ApiException({
    required this.message,
    required this.code,
    this.statusCode,
    this.fieldErrors = const {},
    this.extra = const {},
    this.retryAfter,
  });

  final String message;

  /// Sunucu kodu (`validation_failed`, `invalid_code`, `account_suspended`…) ya da istemci kodu
  /// (`network`, `timeout`, `unknown`).
  final String code;
  final int? statusCode;

  /// Alan → ilk hata mesajı (422 `errors`).
  final Map<String, String> fieldErrors;

  /// Gövdenin tamamı (ek alanlar: `reason`, `attempts_left`, `retry_after`, `resend_available_in`…).
  final Map<String, dynamic> extra;

  /// 429 `Retry-After` (sn) ya da gövdedeki `retry_after`.
  final int? retryAfter;

  bool get isNetwork => code == ApiErrorCode.network || code == ApiErrorCode.timeout;
  bool get isValidation => code == ApiErrorCode.validationFailed || (statusCode == 422 && fieldErrors.isNotEmpty);
  bool get isUnauthenticated => statusCode == 401;
  bool get isBlocked =>
      code == ApiErrorCode.accountSuspended ||
      code == ApiErrorCode.accountBanned ||
      code == ApiErrorCode.accountInactive;

  String? field(String name) => fieldErrors[name];

  static const _genericMessage = 'Bir şeyler ters gitti.';

  factory ApiException.fromDio(DioException e) {
    if (e.error is ApiException) return e.error! as ApiException;
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.transformTimeout:
        return const ApiException(message: 'Biraz uzun sürdü, tekrar dene.', code: ApiErrorCode.timeout);
      case DioExceptionType.connectionError:
        return const ApiException(
          message: 'İnternet bağlantısı yok. Bağlantını kontrol edip tekrar dene.',
          code: ApiErrorCode.network,
        );
      case DioExceptionType.badCertificate:
        return const ApiException(message: 'Sunucuya güvenli bağlantı kurulamadı.', code: ApiErrorCode.network);
      case DioExceptionType.cancel:
        return const ApiException(message: 'İstek iptal edildi.', code: 'cancelled');
      case DioExceptionType.badResponse:
      case DioExceptionType.unknown:
        break;
    }

    final res = e.response;
    if (res == null) {
      return const ApiException(
        message: 'İnternet bağlantısı yok. Bağlantını kontrol edip tekrar dene.',
        code: ApiErrorCode.network,
      );
    }
    return ApiException.fromResponse(res.statusCode, res.data, retryAfterHeader: res.headers.value('retry-after'));
  }

  factory ApiException.fromResponse(int? status, Object? data, {String? retryAfterHeader}) {
    final body = data is Map ? data.cast<String, dynamic>() : <String, dynamic>{};
    final serverMessage = body['message'] is String ? body['message'] as String : null;
    final serverCode = body['code'] is String ? body['code'] as String : null;

    final fieldErrors = <String, String>{};
    final errors = body['errors'];
    if (errors is Map) {
      errors.forEach((k, v) {
        if (v is List && v.isNotEmpty) {
          fieldErrors['$k'] = '${v.first}';
        } else if (v is String) {
          fieldErrors['$k'] = v;
        }
      });
    }

    final retry = int.tryParse(retryAfterHeader ?? '') ?? (body['retry_after'] as num?)?.toInt();

    String fallbackMessage() => switch (status) {
      401 => 'Oturumun sona erdi, tekrar giriş yap.',
      403 => 'Bu işlem için yetkin yok.',
      404 => 'Aradığınız kayıt bulunamadı.',
      422 => fieldErrors.values.isNotEmpty ? fieldErrors.values.first : 'Bilgileri kontrol edip tekrar dene.',
      429 => 'Çok fazla deneme yaptın. Biraz bekleyip tekrar dene.',
      _ => _genericMessage,
    };

    String fallbackCode() => switch (status) {
      401 => ApiErrorCode.unauthenticated,
      403 => ApiErrorCode.forbidden,
      404 => ApiErrorCode.notFound,
      422 => ApiErrorCode.validationFailed,
      429 => ApiErrorCode.rateLimited,
      _ => ApiErrorCode.serverError,
    };

    // 5xx'te sunucunun ham mesajını gösterme.
    final useServerMessage = serverMessage != null && serverMessage.isNotEmpty && (status ?? 500) < 500;

    // Laravel 422 üst mesajına "(and 2 more errors)" ekler; kullanıcıya ilk alan hatasını göster.
    final validationMessage = status == 422 && fieldErrors.isNotEmpty ? fieldErrors.values.first : null;

    return ApiException(
      message: validationMessage ?? (useServerMessage ? serverMessage : fallbackMessage()),
      code: serverCode ?? fallbackCode(),
      statusCode: status,
      fieldErrors: fieldErrors,
      extra: body,
      retryAfter: retry,
    );
  }

  @override
  String toString() => 'ApiException($statusCode, $code): $message';
}

/// Ortak + AUTH hata kodları. Diğer alanların kodları (ör. `card_declined`) kendi feature'larında.
abstract final class ApiErrorCode {
  // Ortak (sözleşme §1)
  static const validationFailed = 'validation_failed';
  static const unauthenticated = 'unauthenticated';
  static const forbidden = 'forbidden';
  static const notFound = 'not_found';
  static const rateLimited = 'rate_limited';
  static const serverError = 'server_error';
  static const accountSuspended = 'account_suspended';
  static const accountBanned = 'account_banned';
  static const accountInactive = 'account_inactive'; // kit: kullanıcı devre dışı → O6

  // İstemci
  static const network = 'network';
  static const timeout = 'timeout';

  // AUTH (backend AuthErrorCode)
  static const invalidCredentials = 'invalid_credentials';
  static const emailNotVerified = 'email_not_verified';
  static const alreadyVerified = 'already_verified';
  static const notAppAccount = 'not_app_account';
  static const invalidCode = 'invalid_code';
  static const codeExpired = 'code_expired';
  static const codeAttemptsExceeded = 'code_attempts_exceeded';
  static const resendTooSoon = 'resend_too_soon';
  static const codeLimitReached = 'code_limit_reached';
}
