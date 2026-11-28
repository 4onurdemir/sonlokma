import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:gunsonu/core/api/api_client.dart';
import 'package:gunsonu/core/config/env.dart';
import 'package:gunsonu/core/models/domain.dart';
import 'package:gunsonu/core/router/routes.dart';
import 'package:gunsonu/core/theme/app_theme.dart';
import 'package:gunsonu/core/theme/theme_controller.dart';
import 'package:gunsonu/core/widgets/app_snackbar.dart';
import 'package:gunsonu/core/widgets/user_avatar.dart';
import 'package:gunsonu/features/auth/data/auth_mock_repository.dart';
import 'package:gunsonu/features/auth/providers/auth_providers.dart';
import 'package:gunsonu/features/profile/data/profile_mock_repository.dart';
import 'package:gunsonu/features/profile/presentation/screens/m11_profil_screen.dart';
import 'package:gunsonu/features/profile/presentation/screens/m12_ayarlar_screen.dart';
import 'package:gunsonu/features/profile/providers/profile_providers.dart';
import 'package:gunsonu/core/router/app_router.dart';
import 'package:gunsonu/features/guide/guide_controller.dart';
import 'package:gunsonu/features/guide/presentation/guide_intro_screen.dart';
import 'package:image_picker/image_picker.dart';

const _customerEmail = 'musteri@gunsonu.test';
const _merchantEmail = 'esnaf@gunsonu.test';

/// Güvenli depo yerine bellekte token (platform kanalı yok).
class _MemoryTokenStorage extends TokenStorage {
  _MemoryTokenStorage(this._value);
  String? _value;
  @override
  String? get token => _value;
  @override
  Future<String?> read() async => _value;
  @override
  Future<void> save(String token) async => _value = token;
  @override
  Future<void> clear() async => _value = null;
  @override
  Future<bool> readFlag(String key) async => false;
  @override
  Future<void> writeFlag(String key, bool value) async {}
}

/// Oturumu hazır başlayan gerçek denetleyici (ad/şifre/fotoğraf/silme gerçek akışla mock'a gider).
class _SignedInAuth extends AuthController {
  _SignedInAuth(this._initial);
  final AppSession _initial;
  @override
  AuthState build() => AuthState(status: AuthStatus.authenticated, session: _initial, locationPrompted: true);
}

class _FakeAvatarPicker extends AvatarPicker {
  const _FakeAvatarPicker({this.path = '/tmp/gunsonu-test-avatar.jpg', this.deny = false});
  final String? path;
  final bool deny;
  @override
  Future<String?> pick(ImageSource source) async {
    if (deny) throw PlatformException(code: 'camera_access_denied');
    return path;
  }
}

AppSession _session({bool merchant = false}) => AppSession(
  user: AppUser(
    id: merchant ? '01MOCKUSER0000000000000002' : '01MOCKUSER0000000000000001',
    name: merchant ? 'Ahmet Lale' : 'Elif Yıldız',
    email: merchant ? _merchantEmail : _customerEmail,
    emailVerified: true,
  ),
  profile: AppProfile(
    role: LabeledValue(merchant ? AppRole.merchant : AppRole.customer, merchant ? 'Esnaf' : 'Müşteri'),
    status: const LabeledValue(AccountStatus.active, 'Aktif'),
  ),
  business: merchant
      ? const SessionBusiness(
          id: '01MOCKBUSINESS000000000001',
          displayName: 'Lale Pastanesi',
          status: LabeledValue(BusinessStatus.approved, 'Onaylandı'),
        )
      : null,
);

/// `/profil` (M11) ve `/ayarlar` (M12) rotalarıyla, mock AUTH'a bağlı uygulama.
Future<ProviderContainer> _pump(
  WidgetTester tester, {
  String initial = AppRoutes.settings,
  bool merchant = false,
  AvatarPicker picker = const _FakeAvatarPicker(),
}) async {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 2.5;
  addTearDown(tester.view.reset);
  MockAuthRepository.reset();

  final storage = _MemoryTokenStorage('mock:${merchant ? _merchantEmail : _customerEmail}');
  final container = ProviderContainer(
    overrides: [
      tokenStorageProvider.overrideWithValue(storage),
      authRepositoryProvider.overrideWithValue(MockAuthRepository(storage, latency: Duration.zero)),
      authControllerProvider.overrideWith(() => _SignedInAuth(_session(merchant: merchant))),
      profileRepositoryProvider.overrideWithValue(MockProfileRepository(delay: Duration.zero)),
      avatarPickerProvider.overrideWithValue(picker),
    ],
  );
  addTearDown(container.dispose);

  final router = GoRouter(
    initialLocation: initial,
    routes: [
      GoRoute(path: AppRoutes.profile, builder: (_, _) => const M11ProfilScreen()),
      GoRoute(path: AppRoutes.settings, builder: (_, _) => const M12AyarlarScreen()),
      GoRoute(path: AppRoutes.intro, builder: (_, _) => const GuideIntroRoute()),
    ],
    errorBuilder: (_, s) => Scaffold(body: Text('ROUTE ${s.uri}')),
  );
  addTearDown(router.dispose);

  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp.router(
        theme: AppTheme.light(),
        routerConfig: router,
        scaffoldMessengerKey: rootMessengerKey,
        locale: const Locale('tr', 'TR'),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return container;
}

Finder _field(String key) => find.descendant(of: find.byKey(Key(key)), matching: find.byType(EditableText));

Future<void> _reveal(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(finder, 200, scrollable: find.byType(Scrollable).first);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Ayarlar müşteri için açılır: hesap, tema, hakkında, çıkış, hesabı sil', (tester) async {
    await _pump(tester);
    expect(find.text('Ayarlar'), findsOneWidget);
    expect(find.text('Elif Yıldız'), findsOneWidget);
    expect(find.text(_customerEmail), findsOneWidget);
    expect(find.text('Şifre değiştir'), findsOneWidget);
    expect(find.text('Sistem'), findsNothing);
    expect(find.text('Açık'), findsOneWidget);
    expect(find.text('Koyu'), findsOneWidget);
    expect(find.text('Bildirimler'), findsNothing); // push altyapısı yok → ölü anahtar yok

    await _reveal(tester, find.byKey(const Key('settings-delete')));
    expect(find.text('KVKK Aydınlatma Metni'), findsOneWidget);
    expect(find.text('Kullanım Koşulları'), findsOneWidget);
    expect(find.text(AppEnv.supportEmail), findsOneWidget);
    expect(find.textContaining('Son Dilim'), findsWidgets);
    expect(find.text('Çıkış yap'), findsOneWidget);
    expect(find.text('Hesabı sil'), findsOneWidget);
    expect(find.byKey(const Key('settings-merchant-delete-note')), findsNothing);
  });

  testWidgets('Ayarlar esnaf için açılır: hesabı sil yerine destek yönlendirmesi', (tester) async {
    await _pump(tester, merchant: true);
    expect(find.text('Ahmet Lale'), findsOneWidget);
    expect(find.text(_merchantEmail), findsOneWidget);

    await _reveal(tester, find.byKey(const Key('settings-merchant-delete-note')));
    expect(find.textContaining('İşletme hesabını silmek için destekle iletişime geç'), findsOneWidget);
    expect(find.text('Hesabı sil'), findsNothing);
    expect(find.text('Çıkış yap'), findsOneWidget);
  });

  testWidgets('KVKK satırı mevcut yasal metin sheet\'ini açar', (tester) async {
    await _pump(tester);
    await _reveal(tester, find.text('KVKK Aydınlatma Metni'));
    await tester.tap(find.text('KVKK Aydınlatma Metni'));
    await tester.pumpAndSettle();
    expect(find.byType(BottomSheet), findsOneWidget);
  });

  testWidgets('profil: avatara dokununca Ayarlar; ad değişince mock\'ta kalıcı ve profil başlığına yansır', (
    tester,
  ) async {
    final container = await _pump(tester, initial: AppRoutes.profile);
    expect(find.text('Elif Yıldız'), findsOneWidget);
    expect(find.text('Ayarlar'), findsOneWidget); // listede belirgin satır

    await tester.tap(find.byKey(const Key('profile-avatar')));
    await tester.pumpAndSettle();
    expect(find.byType(M12AyarlarScreen), findsOneWidget);

    await tester.tap(find.byKey(const Key('settings-name')));
    await tester.pumpAndSettle();
    expect(tester.widget<EditableText>(_field('name-field')).controller.text, 'Elif Yıldız');

    // İstemci doğrulaması (kayıt ekranındaki kural).
    await tester.enterText(_field('name-field'), 'E');
    await tester.tap(find.text('Kaydet'));
    await tester.pumpAndSettle();
    expect(find.text('Adını ve soyadını yaz.'), findsOneWidget);

    await tester.enterText(_field('name-field'), 'Elif Demir');
    await tester.tap(find.text('Kaydet'));
    await tester.pumpAndSettle();
    expect(find.text('Kaydet'), findsNothing);
    expect(find.text('Elif Demir'), findsOneWidget);
    expect(container.read(sessionProvider)?.user.name, 'Elif Demir');

    // Mock'ta kalıcı: yeni `me` çağrısı da yeni adı verir.
    final me = await tester.runAsync(() => container.read(authRepositoryProvider).me());
    expect(me?.user.name, 'Elif Demir');

    // Profil başlığı.
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(M12AyarlarScreen), findsNothing);
    expect(find.text('Elif Demir'), findsOneWidget);
    expect(find.text('Elif Yıldız'), findsNothing);
  });

  testWidgets('profil: "Ayarlar" satırı Ayarlar ekranını açar', (tester) async {
    await _pump(tester, initial: AppRoutes.profile);
    await tester.tap(find.text('Ayarlar'));
    await tester.pumpAndSettle();
    expect(find.byType(M12AyarlarScreen), findsOneWidget);
  });

  testWidgets('şifre değiştir: istemci kuralları, yanlış mevcut şifre alan hatası, doğrusu kapanır', (tester) async {
    final container = await _pump(tester);
    await tester.tap(find.byKey(const Key('settings-password')));
    await tester.pumpAndSettle();

    await tester.enterText(_field('current-password-field'), 'yanlis-sifre');
    await tester.enterText(_field('new-password-field'), '123');
    await tester.enterText(_field('new-password-again-field'), '1234');
    await tester.tap(find.text('Şifreyi güncelle'));
    await tester.pumpAndSettle();
    expect(find.text('Şifre en az 8 karakter olmalı.'), findsOneWidget);
    expect(find.text('Şifreler aynı değil.'), findsOneWidget);

    await tester.enterText(_field('new-password-field'), 'yeni-sifre-1');
    await tester.enterText(_field('new-password-again-field'), 'yeni-sifre-1');
    await tester.tap(find.text('Şifreyi güncelle'));
    await tester.pumpAndSettle();
    expect(find.text('Mevcut şifren hatalı.'), findsOneWidget); // 422 errors.current_password alanın altında
    expect(find.text('Şifreyi güncelle'), findsOneWidget);

    await tester.enterText(_field('current-password-field'), '12345678');
    await tester.tap(find.text('Şifreyi güncelle'));
    await tester.pumpAndSettle();
    expect(find.text('Şifreyi güncelle'), findsNothing);
    expect(find.text('Şifren güncellendi.'), findsOneWidget);

    // Yeni şifre geçerli.
    final login = await tester.runAsync(
      () => container.read(authRepositoryProvider).login(email: _customerEmail, password: 'yeni-sifre-1'),
    );
    expect(login?.session.user.email, _customerEmail);
  });

  testWidgets('tema seçimi themeModeProvider\'ı değiştirir', (tester) async {
    final container = await _pump(tester);
    expect(container.read(themeModeProvider), ThemeMode.light);
    await tester.tap(find.text('Koyu'));
    await tester.pumpAndSettle();
    expect(container.read(themeModeProvider), ThemeMode.dark);
    await tester.tap(find.text('Açık'));
    await tester.pumpAndSettle();
    expect(container.read(themeModeProvider), ThemeMode.light);
  });

  testWidgets('profil fotoğrafı: sheet seçenekleri, galeriden yükleme, kaldırma', (tester) async {
    final container = await _pump(tester);
    await tester.tap(find.byKey(const Key('settings-avatar')));
    await tester.pumpAndSettle();
    expect(find.text('Fotoğraf çek'), findsOneWidget);
    expect(find.text('Galeriden seç'), findsOneWidget);
    expect(find.text('Fotoğrafı kaldır'), findsNothing);

    await tester.tap(find.text('Galeriden seç'));
    await tester.pumpAndSettle();
    expect(container.read(sessionProvider)?.user.avatarUrl, 'file:///tmp/gunsonu-test-avatar.jpg');
    expect(tester.widget<UserAvatar>(find.byType(UserAvatar)).url, 'file:///tmp/gunsonu-test-avatar.jpg');
    expect(find.text('Profil fotoğrafın güncellendi.'), findsOneWidget);

    await tester.tap(find.byKey(const Key('settings-avatar')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Fotoğrafı kaldır'));
    await tester.pumpAndSettle();
    expect(container.read(sessionProvider)?.user.avatarUrl, isNull);
  });

  testWidgets('profil fotoğrafı: kamera izni reddi sessizce geçer', (tester) async {
    final denied = await _pump(tester, picker: const _FakeAvatarPicker(deny: true));
    await tester.tap(find.byKey(const Key('settings-avatar')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Fotoğraf çek'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(denied.read(sessionProvider)?.user.avatarUrl, isNull);
    expect(find.byKey(const Key('settings-avatar-progress')), findsNothing);
  });

  testWidgets('profil fotoğrafı: seçiciden vazgeçilince yükleme olmaz', (tester) async {
    final container = await _pump(tester, picker: const _FakeAvatarPicker(path: null));
    await tester.tap(find.byKey(const Key('settings-avatar')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Galeriden seç'));
    await tester.pumpAndSettle();
    expect(container.read(sessionProvider)?.user.avatarUrl, isNull);
    expect(find.text('Profil fotoğrafın güncellendi.'), findsNothing);
  });

  testWidgets('Nasıl çalışır?: rehber sıfırlanır, tanıtım açılır; bitince Ayarlar\'a dönülür', (tester) async {
    for (final merchant in [false, true]) {
      final container = await _pump(tester, merchant: merchant);
      final guide = container.read(guideControllerProvider.notifier);
      await guide.load();
      await guide.markIntroSeen();
      await guide.markCoachSeen(GuideRole.customer);
      await guide.markCoachSeen(GuideRole.merchant);

      await _reveal(tester, find.byKey(const Key('settings-guide')));
      expect(find.text('Rehberi tekrar göster'), findsOneWidget);
      await tester.tap(find.text('Nasıl çalışır?'));
      await tester.pumpAndSettle();
      expect(find.byType(GuideIntroScreen), findsOneWidget);
      expect(container.read(guideControllerProvider).introSeen, isFalse);

      await tester.tap(find.text('Atla'));
      await tester.pumpAndSettle();
      expect(find.byType(GuideIntroScreen), findsNothing);
      expect(find.byType(M12AyarlarScreen), findsOneWidget);
      final state = container.read(guideControllerProvider);
      expect(state.introSeen, isTrue);
      expect(state.shouldShowCoach(GuideRole.customer), isTrue);
      expect(state.shouldShowCoach(GuideRole.merchant), isTrue);
    }
  });

  testWidgets('hesabı sil: yanlış şifre alan hatası; doğru şifre oturumu temizler', (tester) async {
    final container = await _pump(tester);
    await _reveal(tester, find.byKey(const Key('settings-delete')));
    await tester.tap(find.byKey(const Key('settings-delete')));
    await tester.pumpAndSettle();

    await tester.enterText(_field('delete-password-field'), 'yanlis');
    await tester.tap(find.text('Hesabımı kalıcı olarak sil'));
    await tester.pumpAndSettle();
    expect(find.text('Şifren hatalı.'), findsOneWidget);
    expect(container.read(authControllerProvider).isAuthenticated, isTrue);

    await tester.enterText(_field('delete-password-field'), '12345678');
    await tester.tap(find.text('Hesabımı kalıcı olarak sil'));
    await tester.pumpAndSettle();
    expect(container.read(authControllerProvider).status, AuthStatus.unauthenticated);
    expect(container.read(tokenStorageProvider).token, isNull);
    expect(find.text('Hesabımı kalıcı olarak sil'), findsNothing);
  });

  test('mock: esnaf hesabı silinemez (409, sunucu mesajı)', () async {
    MockAuthRepository.reset();
    final repo = MockAuthRepository(_MemoryTokenStorage('mock:$_merchantEmail'), latency: Duration.zero);
    await expectLater(
      repo.deleteAccount(password: '12345678'),
      throwsA(
        isA<ApiException>()
            .having((e) => e.statusCode, 'statusCode', 409)
            .having((e) => e.message, 'message', 'İşletme hesabını silmek için destekle iletişime geç.'),
      ),
    );
  });

  test('AppUser.avatar_url: yoksa null (1.0.0 backend), varsa okunur ve toJson\'a yazılır', () {
    final old = AppUser.fromJson({'id': 1, 'name': 'Elif', 'email': 'e@x.com', 'email_verified': true});
    expect(old.avatarUrl, isNull);
    final withAvatar = AppUser.fromJson({...old.toJson(), 'avatar_url': 'https://sondilim.com/a.jpg'});
    expect(withAvatar.avatarUrl, 'https://sondilim.com/a.jpg');
    expect(AppUser.fromJson(withAvatar.toJson()).avatarUrl, 'https://sondilim.com/a.jpg');
  });
}
