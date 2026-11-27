import 'package:flutter_test/flutter_test.dart';
import 'package:gunsonu/features/profile/data/profile_mock_repository.dart';
import 'package:gunsonu/features/profile/presentation/screens/m11c_analitigim_screen.dart';
import 'package:gunsonu/features/profile/providers/profile_providers.dart';

import 'profile_test_harness.dart';

void main() {
  final overrides = [profileRepositoryProvider.overrideWithValue(MockProfileRepository(delay: Duration.zero))];

  testWidgets('M11.c açılır: kartlar, grafik, kategoriler', (tester) async {
    await pumpScreen(tester, const M11cAnalitigimScreen(), overrides: overrides);
    expect(find.text('Toplam sipariş'), findsOneWidget);
    expect(find.text('9'), findsOneWidget);
    expect(find.text('1.135 TL'), findsOneWidget);
    expect(find.text('Aylık tasarruf'), findsOneWidget);
    expect(find.text('Pastane/tatlı'), findsOneWidget);
  });

  testWidgets('M11.c dönem değişince veriler yenilenir', (tester) async {
    await pumpScreen(tester, const M11cAnalitigimScreen(), overrides: overrides);
    await tester.tap(find.text('Son 3 ay'));
    await tester.pumpAndSettle();
    expect(find.text('12'), findsOneWidget); // 3 ay × 4 sipariş
    expect(find.text('1.575 TL'), findsOneWidget); // 380 + 455 + 740
  });
}
