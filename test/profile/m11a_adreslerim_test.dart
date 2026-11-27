import 'package:flutter_test/flutter_test.dart';
import 'package:gunsonu/features/profile/data/profile_mock_repository.dart';
import 'package:gunsonu/features/profile/presentation/screens/m11a_adreslerim_screen.dart';
import 'package:gunsonu/features/profile/providers/profile_providers.dart';

import 'profile_test_harness.dart';

void main() {
  testWidgets('M11.a ev ve iş adreslerini listeler', (tester) async {
    await pumpScreen(
      tester,
      const M11aAdreslerimScreen(),
      overrides: [profileRepositoryProvider.overrideWithValue(MockProfileRepository(delay: Duration.zero))],
    );
    expect(find.text('Adreslerim'), findsOneWidget);
    expect(find.text('Ev'), findsOneWidget);
    expect(find.text('İş'), findsOneWidget);
    expect(find.text('Düzenle'), findsNWidgets(2));
  });

  testWidgets('M11.a sil → dialog → Sil; boş kalan tür için ekle kartı çıkar', (tester) async {
    await pumpScreen(
      tester,
      const M11aAdreslerimScreen(),
      overrides: [profileRepositoryProvider.overrideWithValue(MockProfileRepository(delay: Duration.zero))],
    );
    await tester.tap(find.byTooltip('Diğer').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sil'));
    await tester.pumpAndSettle();
    expect(find.text('Ev adresini silmek istiyor musun?'), findsOneWidget);
    await tester.tap(find.text('Sil'));
    await tester.pumpAndSettle();
    expect(find.text('+ Ev adresi ekle'), findsOneWidget);
    expect(find.text('Düzenle'), findsOneWidget);
  });
}
