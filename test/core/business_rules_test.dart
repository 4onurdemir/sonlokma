import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gunsonu/core/config/env.dart';
import 'package:gunsonu/core/models/domain.dart';
import 'package:gunsonu/features/discover/data/discover_mock_repository.dart';
import 'package:gunsonu/features/discover/providers/discover_providers.dart';

class _CountingRepo extends MockDiscoverRepository {
  _CountingRepo() : super(latency: Duration.zero);
  int calls = 0;

  @override
  Future<BusinessRules> businessRules() async {
    calls++;
    return const BusinessRules(commissionRate: 15, cancelWindowMinutes: 90, maxPickupHours: 4);
  }
}

void main() {
  test('iş kuralları adresi API kökünden türetilir (/api/v1/app altında değil)', () {
    expect(
      AppEnv.resolveBusinessRulesUrl('https://sondilim.com/api/v1/app'),
      'https://sondilim.com/api/v1/settings/gun_sonu',
    );
    expect(
      AppEnv.resolveBusinessRulesUrl('http://10.0.2.2:8000/api/v1/app'),
      'http://10.0.2.2:8000/api/v1/settings/gun_sonu',
    );
  });

  test('sözleşme JSON\'u çözülür (data.values)', () {
    final r = BusinessRules.fromJson({
      'group': 'gun_sonu',
      'values': {'commission_rate': 12, 'cancel_window_minutes': 60, 'max_pickup_hours': 3, 'checkin_radius_m': 150},
    });
    expect(r.commissionRate, 12.0);
    expect(r.cancelWindow, const Duration(hours: 1));
    expect(r.maxPickupHours, 3);
    expect(r.cancelWindowLabel, '1 saat');
    expect(
      const BusinessRules(commissionRate: 12, cancelWindowMinutes: 90, maxPickupHours: 3).cancelWindowLabel,
      '90 dakika',
    );
  });

  test('businessRulesProvider sunucudan gelen değeri verir ve tek istek atar', () async {
    final repo = _CountingRepo();
    final c = ProviderContainer(overrides: [discoverRepositoryProvider.overrideWithValue(repo)]);
    addTearDown(c.dispose);
    expect((await c.read(businessRulesProvider.future)).commissionRate, 15);
    expect((await c.read(businessRulesProvider.future)).maxPickupHours, 4);
    expect(repo.calls, 1);
  });
}
