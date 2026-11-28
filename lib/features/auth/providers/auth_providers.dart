import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/config/env.dart';
import '../../../core/widgets/app_snackbar.dart';
import '../data/auth_api_repository.dart';
import '../data/auth_mock_repository.dart';
import '../data/auth_models.dart';
import '../data/auth_repository.dart';
import '../../guide/guide_controller.dart';

export '../data/auth_models.dart';

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AppEnv.useMock
      ? MockAuthRepository(ref.read(tokenStorageProvider))
      : ApiAuthRepository(ref.read(apiClientProvider)),
);

/// Oturum durumu ve yönlendirme kararının tek kaynağı. Router bunu dinler (core/router).
final authControllerProvider = NotifierProvider<AuthController, AuthState>(AuthController.new);

/// Açılış ekranının (O1) en az görünme süresi; ad ve slogan okunabilsin. Testte kısaltılabilir.
final splashMinDurationProvider = Provider<Duration>((_) => const Duration(milliseconds: 1000));

/// Kısayol: giriş yapmış kullanıcının oturumu (yoksa null).
final sessionProvider = Provider<AppSession?>((ref) => ref.watch(authControllerProvider).session);

enum AuthStatus { unknown, unauthenticated, authenticated }

/// Askı/engel bilgisi (O6). Token olmadan da dolabilir (girişte 403).
class BlockedInfo {
  const BlockedInfo({required this.banned, this.reason});
  final bool banned;
  final String? reason;
}

class AuthState {
  const AuthState({
    this.status = AuthStatus.unknown,
    this.session,
    this.locationPrompted = false,
    this.blocked,
    this.bootError,
  });

  final AuthStatus status;
  final AppSession? session;

  /// Müşteriye O5 (konum izni açıklaması) bir kez gösterildi mi.
  final bool locationPrompted;
  final BlockedInfo? blocked;

  /// O1'de `me` ağ/sunucu hatası (Tekrar dene).
  final ApiException? bootError;

  bool get isAuthenticated => status == AuthStatus.authenticated && session != null;

  BlockedInfo? get effectiveBlocked {
    if (blocked != null) return blocked;
    final s = session;
    if (s == null) return null;
    if (s.isBlocked) return BlockedInfo(banned: s.isBanned, reason: s.profile.suspendedReason);
    // Sözleşme §4: işletmesi askıdaki esnaf da O6'ya gider (profil `active` kalır).
    if (s.business?.status.value == BusinessStatus.suspended) return const BlockedInfo(banned: false);
    return null;
  }

  AuthState copyWith({
    AuthStatus? status,
    AppSession? session,
    bool clearSession = false,
    bool? locationPrompted,
    BlockedInfo? blocked,
    bool clearBlocked = false,
    ApiException? bootError,
    bool clearBootError = false,
  }) => AuthState(
    status: status ?? this.status,
    session: clearSession ? null : (session ?? this.session),
    locationPrompted: locationPrompted ?? this.locationPrompted,
    blocked: clearBlocked ? null : (blocked ?? this.blocked),
    bootError: clearBootError ? null : (bootError ?? this.bootError),
  );
}

class AuthController extends Notifier<AuthState> {
  static const _locationPromptedKey = 'location_prompted';

  /// Misafirin girişten önce istediği rota (kaldığı yere dönüş). Bellekte tek değer; router yazar ve tüketir
  /// (`core/router/auth_redirect.dart`). Durumun parçası değildir: değişmesi ekranı/yönlendirmeyi tetiklemez.
  String? returnTo;

  @override
  AuthState build() => const AuthState();

  AuthRepository get _repo => ref.read(authRepositoryProvider);
  TokenStorage get _storage => ref.read(tokenStorageProvider);

  /// O1: kayıtlı token varsa `me` ile oturumu kur. Açılış ekranı en az [splashMinDurationProvider] kadar görünür:
  /// süre oturum yüklemesiyle AYNI ANDA başlar (yükleme daha uzun sürerse ek bekleme olmaz).
  Future<void> bootstrap() async {
    state = state.copyWith(status: AuthStatus.unknown, clearBootError: true);
    final minShown = Future<void>.delayed(ref.read(splashMinDurationProvider));
    // Rehber bayrakları ilk yönlendirmeden önce hazır olsun (tanıtım açılışta yanıp sönmesin).
    final guide = ref.read(guideControllerProvider.notifier);
    await guide.load();
    final next = await _loadSession();
    // Oturumu açık gelen (güncelleyen) kullanıcı uygulamayı biliyor: tanıtım çıkıştan sonra da gösterilmez.
    if (next.isAuthenticated && ref.read(guideControllerProvider).shouldShowIntro) await guide.markIntroSeen();
    await minShown;
    state = next;
  }

  Future<AuthState> _loadSession() async {
    final prompted = await _storage.readFlag(_locationPromptedKey);
    final token = await _storage.read();
    if (token == null || token.isEmpty) {
      return AuthState(status: AuthStatus.unauthenticated, locationPrompted: prompted);
    }
    try {
      final session = await _repo.me();
      return AuthState(status: AuthStatus.authenticated, session: session, locationPrompted: prompted);
    } on ApiException catch (e) {
      if (e.isUnauthenticated) {
        await _storage.clear();
        return AuthState(status: AuthStatus.unauthenticated, locationPrompted: prompted);
      }
      return AuthState(locationPrompted: prompted, bootError: e); // O1 "Tekrar dene"
    }
  }

  /// Hata [ApiException] olarak ekrana fırlar. Askı/engel 403'ünde [AuthState.blocked] dolar (router O6'ya götürür).
  Future<void> login({required String email, required String password}) async {
    try {
      final result = await _repo.login(email: email, password: password);
      await _signIn(result);
    } on ApiException catch (e) {
      if (e.isBlocked) {
        state = state.copyWith(
          blocked: BlockedInfo(banned: e.code == ApiErrorCode.accountBanned, reason: e.extra['reason'] as String?),
        );
      }
      rethrow;
    }
  }

  Future<CodeSentResult> register(RegisterInput input) => _repo.register(input);

  Future<void> verifyEmail({required String email, required String code}) async {
    final result = await _repo.verifyEmail(email: email, code: code);
    await _signIn(result);
  }

  Future<CodeSentResult> resendCode(String email, {CodePurpose purpose = CodePurpose.verify}) =>
      _repo.resendCode(email: email, purpose: purpose);

  Future<String> forgotPassword(String email) => _repo.forgotPassword(email: email);
  Future<void> verifyResetCode(String email, String code) => _repo.verifyResetCode(email: email, code: code);
  Future<String> resetPassword(String email, String code, String password) =>
      _repo.resetPassword(email: email, code: code, password: password);

  /// Oturumu sunucudan tazele (ör. E2 onay yoklaması, profil değişikliği sonrası).
  Future<void> refreshSession() async {
    if (!state.isAuthenticated) return;
    final session = await _repo.me();
    state = state.copyWith(session: session);
  }

  // ---- Ayarlar: `me` gövdesi dönen çağrılar oturumu yerinde günceller (ad/fotoğraf her yerde anında değişir). ----

  Future<void> updateName(String name) async => _setSession(await _repo.updateName(name));
  Future<void> uploadAvatar(String filePath) async => _setSession(await _repo.uploadAvatar(filePath));
  Future<void> removeAvatar() async => _setSession(await _repo.removeAvatar());

  Future<String> changePassword({required String currentPassword, required String password}) =>
      _repo.changePassword(currentPassword: currentPassword, password: password);

  /// Hesabı siler (204) ve yerel oturumu temizler → router misafir Keşfet'e götürür.
  Future<void> deleteAccount(String password) async {
    await _repo.deleteAccount(password: password);
    await _storage.clear();
    state = AuthState(status: AuthStatus.unauthenticated, locationPrompted: state.locationPrompted);
  }

  void _setSession(AppSession session) {
    if (state.isAuthenticated) state = state.copyWith(session: session);
  }

  Future<void> logout() async {
    if (state.isAuthenticated) {
      try {
        await _repo.logout();
      } on ApiException {
        // Sunucu ulaşılamasa da yerelde çıkış yapılır.
      }
    }
    await _storage.clear();
    state = AuthState(status: AuthStatus.unauthenticated, locationPrompted: state.locationPrompted);
  }

  Future<void> markLocationPrompted() async {
    await _storage.writeFlag(_locationPromptedKey, true);
    state = state.copyWith(locationPrompted: true);
  }

  /// Interceptor: token'lı istekte 401.
  void handleUnauthorized() {
    if (state.status != AuthStatus.authenticated) return; // O1 kendi ele alır
    _storage.clear();
    state = AuthState(status: AuthStatus.unauthenticated, locationPrompted: state.locationPrompted);
    AppSnack.show('Oturumun sona erdi, tekrar giriş yap.');
  }

  /// Interceptor: herhangi bir uçta askı/engel 403'ü.
  void handleBlocked(ApiException e) {
    state = state.copyWith(
      blocked: BlockedInfo(banned: e.code == ApiErrorCode.accountBanned, reason: e.extra['reason'] as String?),
    );
  }

  Future<void> _signIn(AuthTokenResult result) async {
    await _storage.save(result.token);
    state = state.copyWith(status: AuthStatus.authenticated, session: result.session, clearBlocked: true);
  }
}
