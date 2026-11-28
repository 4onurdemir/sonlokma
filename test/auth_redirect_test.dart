import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:gunsonu/core/api/api_exception.dart';
import 'package:gunsonu/core/models/domain.dart';
import 'package:gunsonu/core/router/auth_redirect.dart';
import 'package:gunsonu/core/router/routes.dart';
import 'package:gunsonu/features/auth/providers/auth_providers.dart';

AppSession _session({
  String role = AppRole.customer,
  String status = AccountStatus.active,
  bool verified = true,
  SessionBusiness? business,
}) => AppSession(
  user: AppUser(id: '1', name: 'Elif', email: 'e@x.com', emailVerified: verified),
  profile: AppProfile(role: LabeledValue(role, role), status: LabeledValue(status, status)),
  business: business,
);

SessionBusiness _biz(String status) =>
    SessionBusiness(id: 'b', displayName: 'Lale', status: LabeledValue(status, status));

AuthState _auth(AppSession s, {bool prompted = true}) =>
    AuthState(status: AuthStatus.authenticated, session: s, locationPrompted: prompted);

class _At extends Fake implements GoRouterState {
  _At(this.matchedLocation);
  @override
  final String matchedLocation;
}

void main() {
  group('/ayarlar izinleri', () {
    String? go(AuthState a) => authRedirect(a, _At(AppRoutes.settings));

    test('müşteri ve esnaf (onaylı, onay bekleyen, işletmesiz) açabilir', () {
      expect(go(_auth(_session())), isNull);
      expect(go(_auth(_session(role: AppRole.merchant, business: _biz('approved')))), isNull);
      expect(go(_auth(_session(role: AppRole.merchant, business: _biz('pending')))), isNull);
      expect(go(_auth(_session(role: AppRole.merchant))), isNull);
    });

    test('oturumsuz girişe, doğrulanmamış O4\'e, askıdaki O6\'ya gider', () {
      expect(go(const AuthState(status: AuthStatus.unauthenticated)), AppRoutes.login);
      expect(go(_auth(_session(verified: false))), AppRoutes.verifyEmailFor('e@x.com'));
      expect(go(_auth(_session(status: AccountStatus.suspended))), AppRoutes.suspended);
    });

    test('rol sınırı Ayarlar dışında değişmedi', () {
      final merchant = _auth(_session(role: AppRole.merchant, business: _biz('approved')));
      expect(authRedirect(merchant, _At(AppRoutes.profile)), AppRoutes.merchantHome);
      expect(authRedirect(_auth(_session()), _At(AppRoutes.merchantHome)), AppRoutes.discover);
    });
  });

  test('oturum bilinmiyorken splash', () {
    expect(homeFor(const AuthState()), AppRoutes.login);
  });

  test('müşteri ana ekranı: konum sorulmadıysa O5, sorulduysa Keşfet', () {
    expect(homeFor(_auth(_session(), prompted: false)), AppRoutes.locationPermission);
    expect(homeFor(_auth(_session())), AppRoutes.discover);
  });

  test('esnaf ana ekranı işletme durumuna göre', () {
    expect(homeFor(_auth(_session(role: AppRole.merchant))), AppRoutes.merchantRegister);
    expect(homeFor(_auth(_session(role: AppRole.merchant, business: _biz('pending')))), AppRoutes.merchantPending);
    expect(homeFor(_auth(_session(role: AppRole.merchant, business: _biz('rejected')))), AppRoutes.merchantPending);
    expect(homeFor(_auth(_session(role: AppRole.merchant, business: _biz('approved')))), AppRoutes.merchantHome);
  });

  test('askıdaki oturum engel bilgisi verir', () {
    final a = _auth(_session(status: AccountStatus.suspended));
    expect(a.effectiveBlocked, isNotNull);
    expect(a.effectiveBlocked!.banned, isFalse);
  });

  test('ApiException 422 alan hatalarını açar', () {
    final e = ApiException.fromResponse(422, {
      'message': 'Bu e-posta ile zaten bir hesap var.',
      'code': 'validation_failed',
      'errors': {
        'email': ['Bu e-posta ile zaten bir hesap var.'],
      },
    });
    expect(e.isValidation, isTrue);
    expect(e.field('email'), 'Bu e-posta ile zaten bir hesap var.');
  });

  test('5xx sunucu mesajını gizler', () {
    final e = ApiException.fromResponse(500, {'message': 'SQLSTATE...'});
    expect(e.message, 'Bir şeyler ters gitti.');
  });
}
