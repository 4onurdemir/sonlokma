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
  @override
  Uri get uri => Uri.parse(matchedLocation);
}

/// Sorgulu adres (`matchedLocation` yalnız yol).
class _AtUri extends Fake implements GoRouterState {
  _AtUri(String location) : uri = Uri.parse(location);
  @override
  final Uri uri;
  @override
  String get matchedLocation => uri.path;
}

const _guest = AuthState(status: AuthStatus.unauthenticated, locationPrompted: true);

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

  group('ilk açılış tanıtımı', () {
    const first = AuthState(status: AuthStatus.unauthenticated);

    test('misafir ilk açılışta her yerden tanıtıma gider (O5/Keşfet\'ten önce)', () {
      for (final loc in [AppRoutes.splash, AppRoutes.locationPermission, AppRoutes.discover, AppRoutes.login]) {
        expect(authRedirect(first, _At(loc), showIntro: true), AppRoutes.intro, reason: loc);
      }
      expect(authRedirect(first, _At(AppRoutes.intro), showIntro: true), isNull);
      // Oturum durumu bilinmeden (O1) tanıtım açılmaz.
      expect(authRedirect(const AuthState(), _At(AppRoutes.intro), showIntro: true), AppRoutes.splash);
    });

    test('görüldükten sonra akış O5 → Keşfet; tanıtım rotası ana ekrana döner', () {
      expect(authRedirect(first, _At(AppRoutes.intro)), AppRoutes.locationPermission);
      expect(authRedirect(first, _At(AppRoutes.splash)), AppRoutes.locationPermission);
      expect(authRedirect(_guest, _At(AppRoutes.intro)), AppRoutes.discover);
      expect(authRedirect(_guest, _At(AppRoutes.splash)), AppRoutes.discover);
    });

    test('oturumlu kullanıcıya zorlanmaz; yalnız Ayarlar\'dan (tekrar) açılır', () {
      final customer = _auth(_session());
      final merchant = _auth(_session(role: AppRole.merchant, business: _biz('approved')));
      expect(authRedirect(customer, _At(AppRoutes.splash), showIntro: true), AppRoutes.discover);
      expect(authRedirect(customer, _At(AppRoutes.discover), showIntro: true), isNull);
      expect(authRedirect(merchant, _At(AppRoutes.merchantHome), showIntro: true), isNull);
      expect(authRedirect(customer, _At(AppRoutes.intro), showIntro: true), AppRoutes.discover);
      expect(authRedirect(merchant, _At(AppRoutes.intro)), AppRoutes.merchantHome);
      for (final showIntro in [true, false]) {
        expect(authRedirect(customer, _AtUri(AppRoutes.introReplay), showIntro: showIntro), isNull);
        expect(authRedirect(merchant, _AtUri(AppRoutes.introReplay), showIntro: showIntro), isNull);
      }
      // Askı tanıtımdan önce gelir.
      final suspended = _auth(_session(status: AccountStatus.suspended));
      expect(authRedirect(suspended, _AtUri(AppRoutes.introReplay)), AppRoutes.suspended);
    });

    test('dönüş hedefi (returnTo) tanıtım sırasında korunur', () {
      const target = '/odeme/5';
      // Tanıtıma yönlendirilirken ve tanıtım ekranındayken hedef silinmez.
      expect(nextReturnTo(first, _At(AppRoutes.discover), AppRoutes.intro, target), target);
      expect(nextReturnTo(first, _At(AppRoutes.intro), null, target), target);
      // Tanıtım hedef üretmez.
      expect(nextReturnTo(first, _At(AppRoutes.intro), null, null), isNull);
      expect(nextReturnTo(first, _At(AppRoutes.checkout('5')), AppRoutes.intro, null), isNull);
    });
  });

  group('misafir (oturumsuz)', () {
    String? at(String loc, {AuthState auth = _guest}) => authRedirect(auth, _At(loc));

    test('açılıştan Keşfet\'e gider; konum izni (O5) yalnız bir kez', () {
      expect(at(AppRoutes.splash), AppRoutes.discover);
      const first = AuthState(status: AuthStatus.unauthenticated);
      expect(at(AppRoutes.splash, auth: first), AppRoutes.locationPermission);
      expect(at(AppRoutes.locationPermission, auth: first), isNull);
      expect(homeFor(_guest), AppRoutes.discover);
    });

    test('Keşfet, Vitrin, ilan, esnaf profili ve giriş akışı açık', () {
      for (final loc in [
        AppRoutes.discover,
        AppRoutes.discoverList,
        AppRoutes.goingHome,
        AppRoutes.showcase,
        AppRoutes.listing('5'),
        AppRoutes.business('9'),
        AppRoutes.locationPermission,
        AppRoutes.login,
        AppRoutes.register,
        AppRoutes.verifyEmail,
        AppRoutes.forgot,
      ]) {
        expect(at(loc), isNull, reason: loc);
      }
    });

    test('hesap gerektiren rotalar girişe gider ve dönüş hedefi olur', () {
      for (final loc in [
        AppRoutes.orders,
        AppRoutes.profile,
        AppRoutes.addresses,
        AppRoutes.checkout('5'),
        AppRoutes.order('1'),
        AppRoutes.report(type: 'listing', id: '5'),
        AppRoutes.addressNew,
        AppRoutes.myAnalytics,
        AppRoutes.settings,
        AppRoutes.merchantHome,
      ]) {
        expect(at(loc), AppRoutes.login, reason: loc);
        expect(nextReturnTo(_guest, _At(loc), AppRoutes.login, null), loc);
      }
    });

    test('hedef giriş akışında korunur, açık bir ekrana dönülünce (vazgeçti) silinir', () {
      const target = '/odeme/5';
      expect(nextReturnTo(_guest, _At(AppRoutes.login), null, target), target);
      expect(nextReturnTo(_guest, _At(AppRoutes.register), null, target), target);
      expect(nextReturnTo(_guest, _At(AppRoutes.verifyEmail), null, target), target);
      expect(nextReturnTo(_guest, _At(AppRoutes.discover), null, target), isNull);
      expect(nextReturnTo(_guest, _At(AppRoutes.listing('5')), null, target), isNull);
    });
  });

  group('kaldığı yere dönüş', () {
    const target = '/odeme/5';

    test('müşteri girişten sonra hedefe gider (giriş ekranı Keşfet\'in üstündeyken de) ve hedef tüketilir', () {
      final customer = _auth(_session());
      expect(authRedirect(customer, _At(AppRoutes.login), returnTo: target), target);
      expect(authRedirect(customer, _At(AppRoutes.discover), returnTo: target), target);
      expect(authRedirect(customer, _At(target), returnTo: target), isNull);
      expect(nextReturnTo(customer, _At(AppRoutes.login), target, target), isNull);
      // Hedef yoksa eskisi gibi ana ekran.
      expect(authRedirect(customer, _At(AppRoutes.login)), AppRoutes.discover);
    });

    test('esnaf girişinde hedef atılır, esnaf ana akışına gidilir', () {
      final merchant = _auth(_session(role: AppRole.merchant, business: _biz('approved')));
      expect(authRedirect(merchant, _At(AppRoutes.login), returnTo: target), AppRoutes.merchantHome);
      expect(authRedirect(merchant, _At(AppRoutes.discover), returnTo: target), AppRoutes.merchantHome);
      expect(nextReturnTo(merchant, _At(AppRoutes.login), AppRoutes.merchantHome, target), isNull);
    });

    test('e-posta doğrulanana (O4) ve askı (O6) çözülene kadar hedef bekler', () {
      final unverified = _auth(_session(verified: false));
      final o4 = AppRoutes.verifyEmailFor('e@x.com');
      expect(authRedirect(unverified, _At(AppRoutes.login), returnTo: target), o4);
      expect(nextReturnTo(unverified, _At(AppRoutes.login), o4, target), target);
      final suspended = _auth(_session(status: AccountStatus.suspended));
      expect(authRedirect(suspended, _At(AppRoutes.login), returnTo: target), AppRoutes.suspended);
      expect(nextReturnTo(suspended, _At(AppRoutes.login), AppRoutes.suspended, target), target);
    });
  });

  test('oturum bilinmiyorken splash', () {
    expect(authRedirect(const AuthState(), _At(AppRoutes.discover)), AppRoutes.splash);
    expect(authRedirect(const AuthState(), _At(AppRoutes.splash)), isNull);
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
