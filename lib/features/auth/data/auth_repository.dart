import 'auth_models.dart';

/// AUTH uçları (`/api/v1/app/auth/...`). Hata durumunda [ApiException] fırlatır.
///
/// Uygulamalar: [ApiAuthRepository] (gerçek), [MockAuthRepository] (`--dart-define=MOCK=true`).
abstract interface class AuthRepository {
  /// 201 → kod gönderildi; token yok (O4'e geç).
  Future<CodeSentResult> register(RegisterInput input);

  /// Doğru kod → token + oturum.
  Future<AuthTokenResult> verifyEmail({required String email, required String code});

  Future<CodeSentResult> resendCode({required String email, CodePurpose purpose = CodePurpose.verify});

  /// Hatalar: `invalid_credentials` (422), `email_not_verified` (403), `account_suspended`/`account_banned` (403 + reason).
  Future<AuthTokenResult> login({required String email, required String password});

  Future<AppSession> me();

  Future<void> logout();

  /// Her zaman 202 döner (hesap varlığı sızdırılmaz). Dönen değer sunucu mesajı.
  Future<String> forgotPassword({required String email});

  /// Kodu harcamadan sınar.
  Future<void> verifyResetCode({required String email, required String code});

  /// Başarıda bütün token'lar silinir; istemci girişe döner. Dönen değer sunucu mesajı.
  Future<String> resetPassword({required String email, required String code, required String password});

  // ---- Ayarlar (oturumlu). `me` gövdesi dönenler güncel oturumu verir. ----

  /// `PATCH /auth/me` `{name}`.
  Future<AppSession> updateName(String name);

  /// `POST /auth/me/avatar` (multipart `avatar`). [filePath] yerel dosya (yükleme öncesi küçültülmüş).
  Future<AppSession> uploadAvatar(String filePath);

  /// `DELETE /auth/me/avatar`.
  Future<AppSession> removeAvatar();

  /// `POST /auth/change-password`. Yanlış mevcut şifre → 422 `errors.current_password`. Dönen değer sunucu mesajı.
  Future<String> changePassword({required String currentPassword, required String password});

  /// `DELETE /auth/me` `{password}` → 204. Yanlış şifre 422 `errors.password`; esnaf 409 (destekle iletişim).
  Future<void> deleteAccount({required String password});
}
