import '../../../core/api/api_exception.dart';
import '../../../core/api/token_storage.dart';
import '../../../core/models/domain.dart';
import 'auth_models.dart';
import 'auth_repository.dart';

/// Bellekte sahte AUTH. Doğrulama/sıfırlama kodu her zaman **123456**, şifreler **12345678**.
///
/// Hazır hesaplar:
/// - `musteri@gunsonu.test`   müşteri
/// - `esnaf@gunsonu.test`     esnaf, onaylı (Lale Pastanesi)
/// - `yeniesnaf@gunsonu.test` esnaf, işletme kaydı yok (→ E1)
/// - `bekleyen@gunsonu.test`  esnaf, onay bekliyor (→ E2)
/// - `askida@gunsonu.test`    askıya alınmış müşteri (→ O6)
/// - `dogrulanmamis@gunsonu.test` e-postası doğrulanmamış (→ O4)
class MockAuthRepository implements AuthRepository {
  MockAuthRepository(this._storage, {this._latency = const Duration(milliseconds: 450)});
  final TokenStorage _storage;
  final Duration _latency;

  static const mockCode = '123456';
  static final Map<String, _MockUser> _users = _seed();

  /// Testler arasında hazır hesaplara dön.
  static void reset() => _users
    ..clear()
    ..addAll(_seed());

  static Map<String, _MockUser> _seed() => {
    for (final u in [
      _MockUser('01MOCKUSER0000000000000001', 'Elif Yıldız', 'musteri@gunsonu.test', AppRole.customer),
      _MockUser(
        '01MOCKUSER0000000000000002',
        'Ahmet Lale',
        'esnaf@gunsonu.test',
        AppRole.merchant,
        business: const SessionBusiness(
          id: '01MOCKBUSINESS000000000001',
          displayName: 'Lale Pastanesi',
          status: LabeledValue(BusinessStatus.approved, 'Onaylandı'),
        ),
      ),
      _MockUser('01MOCKUSER0000000000000003', 'Mert Kaya', 'yeniesnaf@gunsonu.test', AppRole.merchant),
      _MockUser(
        '01MOCKUSER0000000000000004',
        'Zeynep Fırın',
        'bekleyen@gunsonu.test',
        AppRole.merchant,
        business: const SessionBusiness(
          id: '01MOCKBUSINESS000000000009',
          displayName: 'Firuzköy Fırını',
          status: LabeledValue(BusinessStatus.pending, 'Onay bekliyor'),
        ),
      ),
      _MockUser(
        '01MOCKUSER0000000000000005',
        'Can Demir',
        'askida@gunsonu.test',
        AppRole.customer,
        status: AccountStatus.suspended,
        suspendedReason: '3 siparişi teslim almadığın için hesabın askıya alındı.',
      ),
      _MockUser(
        '01MOCKUSER0000000000000006',
        'Deniz Ak',
        'dogrulanmamis@gunsonu.test',
        AppRole.customer,
        verified: false,
      ),
    ])
      u.email: u,
  };

  @override
  Future<CodeSentResult> register(RegisterInput input) async {
    await Future<void>.delayed(_latency);
    final email = input.email.trim().toLowerCase();
    final existing = _users[email];
    if (existing != null && existing.verified) {
      throw const ApiException(
        message: 'Bu e-posta ile zaten bir hesap var.',
        code: ApiErrorCode.validationFailed,
        statusCode: 422,
        fieldErrors: {'email': 'Bu e-posta ile zaten bir hesap var.'},
      );
    }
    _users[email] = _MockUser(
      '01MOCKUSER${DateTime.now().millisecondsSinceEpoch}'.padRight(26, '0').substring(0, 26),
      input.name.trim(),
      email,
      input.role,
      verified: false,
      password: input.password,
    );
    return CodeSentResult(message: '$email adresine 6 haneli bir kod gönderdik.', email: email);
  }

  @override
  Future<AuthTokenResult> verifyEmail({required String email, required String code}) async {
    await Future<void>.delayed(_latency);
    final user = _users[email.toLowerCase()];
    if (user == null) throw _invalidCode;
    if (user.verified) {
      throw const ApiException(
        message: 'Bu hesap zaten doğrulanmış.',
        code: ApiErrorCode.alreadyVerified,
        statusCode: 409,
      );
    }
    if (code != mockCode) throw _invalidCode;
    user.verified = true;
    return _tokenFor(user);
  }

  @override
  Future<CodeSentResult> resendCode({required String email, CodePurpose purpose = CodePurpose.verify}) async {
    await Future<void>.delayed(_latency);
    return CodeSentResult(message: 'Yeni kod gönderildi.', email: email);
  }

  @override
  Future<AuthTokenResult> login({required String email, required String password}) async {
    await Future<void>.delayed(_latency);
    final user = _users[email.trim().toLowerCase()];
    if (user == null || user.password != password) {
      throw const ApiException(
        message: 'E-posta ya da şifre hatalı.',
        code: ApiErrorCode.invalidCredentials,
        statusCode: 422,
      );
    }
    if (!user.verified) {
      throw ApiException(
        message: 'E-postanı doğrulaman gerekiyor. Yeni kod gönderdik.',
        code: ApiErrorCode.emailNotVerified,
        statusCode: 403,
        extra: {'code_sent': true, 'resend_available_in': 60, 'email': user.email},
      );
    }
    if (user.status != AccountStatus.active) {
      final banned = user.status == AccountStatus.banned;
      throw ApiException(
        message: banned ? 'Hesabın kapatıldı.' : 'Hesabın askıya alındı.',
        code: banned ? ApiErrorCode.accountBanned : ApiErrorCode.accountSuspended,
        statusCode: 403,
        extra: {'reason': user.suspendedReason},
      );
    }
    return _tokenFor(user);
  }

  @override
  Future<AppSession> me() async {
    await Future<void>.delayed(_latency);
    return (await _current()).session;
  }

  /// Token'ın sahibi; yoksa 401.
  Future<_MockUser> _current() async {
    final token = _storage.token ?? await _storage.read();
    final email = token != null && token.startsWith('mock:') ? token.substring(5) : null;
    final user = email == null ? null : _users[email];
    if (user == null) {
      throw const ApiException(
        message: 'Oturumun sona erdi, tekrar giriş yap.',
        code: ApiErrorCode.unauthenticated,
        statusCode: 401,
      );
    }
    return user;
  }

  @override
  Future<AppSession> updateName(String name) async {
    await Future<void>.delayed(_latency);
    final user = await _current();
    user.name = name.trim();
    return user.session;
  }

  @override
  Future<AppSession> uploadAvatar(String filePath) async {
    await Future<void>.delayed(_latency);
    final user = await _current();
    user.avatarUrl = Uri.file(filePath).toString(); // mock: yerel dosya (UserAvatar `file://` de çizer)
    return user.session;
  }

  @override
  Future<AppSession> removeAvatar() async {
    await Future<void>.delayed(_latency);
    final user = await _current();
    user.avatarUrl = null;
    return user.session;
  }

  @override
  Future<String> changePassword({required String currentPassword, required String password}) async {
    await Future<void>.delayed(_latency);
    final user = await _current();
    if (user.password != currentPassword) {
      throw const ApiException(
        message: 'Mevcut şifren hatalı.',
        code: ApiErrorCode.validationFailed,
        statusCode: 422,
        fieldErrors: {'current_password': 'Mevcut şifren hatalı.'},
      );
    }
    user.password = password;
    return 'Şifren güncellendi.';
  }

  @override
  Future<void> deleteAccount({required String password}) async {
    await Future<void>.delayed(_latency);
    final user = await _current();
    if (user.password != password) {
      throw const ApiException(
        message: 'Şifren hatalı.',
        code: ApiErrorCode.validationFailed,
        statusCode: 422,
        fieldErrors: {'password': 'Şifren hatalı.'},
      );
    }
    if (user.role == AppRole.merchant) {
      throw const ApiException(
        message: 'İşletme hesabını silmek için destekle iletişime geç.',
        code: 'merchant_account',
        statusCode: 409,
      );
    }
    _users.remove(user.email);
  }

  @override
  Future<void> logout() async => Future<void>.delayed(const Duration(milliseconds: 200));

  @override
  Future<String> forgotPassword({required String email}) async {
    await Future<void>.delayed(_latency);
    return 'Bu e-posta ile bir hesap varsa sıfırlama kodu gönderdik.';
  }

  @override
  Future<void> verifyResetCode({required String email, required String code}) async {
    await Future<void>.delayed(_latency);
    if (code != mockCode) throw _invalidCode;
  }

  @override
  Future<String> resetPassword({required String email, required String code, required String password}) async {
    await Future<void>.delayed(_latency);
    if (code != mockCode) throw _invalidCode;
    _users[email.toLowerCase()]?.password = password;
    return 'Şifren güncellendi. Yeni şifrenle giriş yap.';
  }

  static const _invalidCode = ApiException(
    message: 'Kod hatalı. Tekrar dene.',
    code: ApiErrorCode.invalidCode,
    statusCode: 422,
    extra: {'attempts_left': 4},
  );

  AuthTokenResult _tokenFor(_MockUser u) => AuthTokenResult(token: 'mock:${u.email}', session: u.session);
}

class _MockUser {
  _MockUser(
    this.id,
    this.name,
    this.email,
    this.role, {
    this.business,
    this.status = AccountStatus.active,
    this.suspendedReason,
    this.verified = true,
    this.password = '12345678',
  });

  final String id;
  String name;
  String? avatarUrl;
  final String email;
  final String role;
  final SessionBusiness? business;
  final String status;
  final String? suspendedReason;
  bool verified;
  String password;

  AppSession get session => AppSession(
    user: AppUser(id: id, name: name, email: email, emailVerified: verified, avatarUrl: avatarUrl),
    profile: AppProfile(
      role: LabeledValue(role, role == AppRole.customer ? 'Müşteri' : 'Esnaf'),
      status: LabeledValue(status, switch (status) {
        AccountStatus.suspended => 'Askıda',
        AccountStatus.banned => 'Engelli',
        _ => 'Aktif',
      }),
      suspendedReason: suspendedReason,
    ),
    business: business,
  );
}
