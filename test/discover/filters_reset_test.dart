import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gunsonu/core/models/domain.dart';
import 'package:gunsonu/features/auth/providers/auth_providers.dart';
import 'package:gunsonu/features/discover/providers/discover_providers.dart';

AuthState _signedIn(String id) => AuthState(
  status: AuthStatus.authenticated,
  session: AppSession(
    user: AppUser(id: id, name: 'Elif', email: 'e@x.com', emailVerified: true),
    profile: const AppProfile(
      role: LabeledValue(AppRole.customer, 'Müşteri'),
      status: LabeledValue(AccountStatus.active, 'Aktif'),
    ),
  ),
);

class _FakeAuth extends AuthController {
  @override
  AuthState build() => _signedIn('1');
  void set(AuthState s) => state = s;
}

void main() {
  test('Keşfet araması oturum içinde korunur, çıkışta ve hesap değişiminde sıfırlanır', () {
    final auth = _FakeAuth();
    final c = ProviderContainer(overrides: [authControllerProvider.overrideWith(() => auth)]);
    addTearDown(c.dispose);

    c.read(discoverFiltersProvider.notifier).setSearch('pasta');
    c.read(discoverFiltersProvider.notifier).toggleSurprise();
    expect(c.read(discoverFiltersProvider).search, 'pasta');

    // Aynı hesap (oturum tazeleme): süzgeç kalır.
    auth.set(_signedIn('1'));
    expect(c.read(discoverFiltersProvider).search, 'pasta');
    expect(c.read(discoverFiltersProvider).type, 'surprise');

    // Çıkış → başka hesap: temiz başlar.
    auth.set(const AuthState(status: AuthStatus.unauthenticated));
    auth.set(_signedIn('2'));
    expect(c.read(discoverFiltersProvider), const DiscoverFilters());
  });
}
