import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gunsonu/core/api/api_client.dart';
import 'package:gunsonu/features/auth/data/auth_mock_repository.dart';
import 'package:gunsonu/features/auth/providers/auth_providers.dart';

class _MemoryTokens extends TokenStorage {
  _MemoryTokens(this._value);
  final String? _value;
  @override
  String? get token => _value;
  @override
  Future<String?> read() async => _value;
  @override
  Future<bool> readFlag(String key) async => true;
  @override
  Future<void> clear() async {}
}

/// `me` yanıtı [latency] kadar gecikir (yavaş ağ).
class _SlowAuth extends MockAuthRepository {
  _SlowAuth(super.storage, this.latency);
  final Duration latency;
  @override
  Future<AppSession> me() async {
    await Future<void>.delayed(latency);
    return super.me();
  }
}

ProviderContainer _container({String? token, Duration? meLatency, Duration? minDuration}) {
  final storage = _MemoryTokens(token);
  final c = ProviderContainer(
    overrides: [
      tokenStorageProvider.overrideWithValue(storage),
      authRepositoryProvider.overrideWithValue(_SlowAuth(storage, meLatency ?? Duration.zero)),
      if (minDuration != null) splashMinDurationProvider.overrideWithValue(minDuration),
    ],
  );
  addTearDown(c.dispose);
  return c;
}

void main() {
  // testWidgets sahte saatle koşar: `tester.pump(süre)` zamanı ilerletir.
  testWidgets('oturum yokken (yükleme anlık) açılış yine de ~1 sn sürer', (tester) async {
    final c = _container();
    c.read(authControllerProvider.notifier).bootstrap();

    await tester.pump(const Duration(milliseconds: 950));
    expect(c.read(authControllerProvider).status, AuthStatus.unknown);

    await tester.pump(const Duration(milliseconds: 50));
    expect(c.read(authControllerProvider).status, AuthStatus.unauthenticated);
  });

  testWidgets('en az süre yüklemeyle paralel: yükleme uzunsa ek bekleme yok', (tester) async {
    // Mock `me` kendi 450 ms'sine ek 1550 ms → toplam 2000 ms; en az süre (1 sn) bunun içinde erir.
    final c = _container(token: 'mock:musteri@gunsonu.test', meLatency: const Duration(milliseconds: 1550));
    c.read(authControllerProvider.notifier).bootstrap();

    await tester.pump(const Duration(milliseconds: 1990));
    expect(c.read(authControllerProvider).status, AuthStatus.unknown);

    await tester.pump(const Duration(milliseconds: 10));
    expect(c.read(authControllerProvider).status, AuthStatus.authenticated);
  });

  testWidgets('süre enjekte edilebilir (testte kısaltma)', (tester) async {
    final c = _container(minDuration: Duration.zero);
    c.read(authControllerProvider.notifier).bootstrap();
    await tester.pump(Duration.zero);
    expect(c.read(authControllerProvider).status, AuthStatus.unauthenticated);
  });
}
