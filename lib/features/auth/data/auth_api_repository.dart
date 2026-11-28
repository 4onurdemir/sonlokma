import 'dart:io' show Platform;

import 'package:dio/dio.dart' show FormData, MultipartFile;

import '../../../core/config/app_info.dart';
import '../../../core/api/api_client.dart';
import 'auth_models.dart';
import 'auth_repository.dart';

class ApiAuthRepository implements AuthRepository {
  ApiAuthRepository(this._api);
  final ApiClient _api;

  static String get _deviceName => '${AppInfo.name} ${Platform.isAndroid ? 'Android' : Platform.operatingSystem}';

  @override
  Future<CodeSentResult> register(RegisterInput input) async {
    final body = await _api.postJson(
      '/auth/register',
      body: {
        'role': input.role,
        'name': input.name.trim(),
        'email': input.email.trim(),
        'password': input.password,
        'password_confirmation': input.password,
        'terms_accepted': input.termsAccepted,
      },
    );
    return CodeSentResult.fromJson(body, email: input.email.trim());
  }

  @override
  Future<AuthTokenResult> verifyEmail({required String email, required String code}) async {
    final body = await _api.postJson(
      '/auth/verify-email',
      body: {'email': email, 'code': code, 'device_name': _deviceName},
    );
    return AuthTokenResult.fromJson(body);
  }

  @override
  Future<CodeSentResult> resendCode({required String email, CodePurpose purpose = CodePurpose.verify}) async {
    final body = await _api.postJson('/auth/resend-code', body: {'email': email, 'purpose': purpose.name});
    return CodeSentResult.fromJson(body, email: email);
  }

  @override
  Future<AuthTokenResult> login({required String email, required String password}) async {
    final body = await _api.postJson(
      '/auth/login',
      body: {'email': email.trim(), 'password': password, 'device_name': _deviceName},
    );
    return AuthTokenResult.fromJson(body);
  }

  @override
  Future<AppSession> me() async => AppSession.fromJson(await _api.getJson('/auth/me'));

  @override
  Future<void> logout() async {
    await _api.postJson('/auth/logout');
  }

  @override
  Future<String> forgotPassword({required String email}) async {
    final body = await _api.postJson('/auth/forgot-password', body: {'email': email.trim()});
    return '${body['message'] ?? 'Bu e-posta ile bir hesap varsa sıfırlama kodu gönderdik.'}';
  }

  @override
  Future<void> verifyResetCode({required String email, required String code}) async {
    await _api.postJson('/auth/verify-reset-code', body: {'email': email, 'code': code});
  }

  @override
  Future<String> resetPassword({required String email, required String code, required String password}) async {
    final body = await _api.postJson(
      '/auth/reset-password',
      body: {'email': email, 'code': code, 'password': password, 'password_confirmation': password},
    );
    return '${body['message'] ?? 'Şifren güncellendi. Yeni şifrenle giriş yap.'}';
  }

  @override
  Future<AppSession> updateName(String name) async =>
      AppSession.fromJson(await _api.patchJson('/auth/me', body: {'name': name.trim()}));

  @override
  Future<AppSession> uploadAvatar(String filePath) async {
    final form = FormData()
      ..files.add(
        MapEntry('avatar', await MultipartFile.fromFile(filePath, filename: filePath.split(RegExp(r'[/\\]')).last)),
      );
    return AppSession.fromJson(await _api.postMultipart('/auth/me/avatar', form));
  }

  @override
  Future<AppSession> removeAvatar() async => AppSession.fromJson(await _api.deleteJson('/auth/me/avatar'));

  @override
  Future<String> changePassword({required String currentPassword, required String password}) async {
    final body = await _api.postJson(
      '/auth/change-password',
      body: {'current_password': currentPassword, 'password': password, 'password_confirmation': password},
    );
    return '${body['message'] ?? 'Şifren güncellendi.'}';
  }

  @override
  Future<void> deleteAccount({required String password}) async {
    await _api.deleteJson('/auth/me', body: {'password': password});
  }
}
