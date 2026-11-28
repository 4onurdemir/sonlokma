import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gunsonu/core/api/api_client.dart';
import 'package:gunsonu/features/guide/guide_controller.dart';

import 'guide_test_helpers.dart';

void main() {
  late FakeFlagStorage storage;

  ProviderContainer container() {
    final c = ProviderContainer(overrides: [tokenStorageProvider.overrideWithValue(storage)]);
    addTearDown(c.dispose);
    return c;
  }

  setUp(() => storage = FakeFlagStorage());

  test('yüklenmeden hiçbir şey gösterilmez; yüklenince ilk açılışta hepsi gösterilir', () async {
    final c = container();
    expect(c.read(guideControllerProvider).shouldShowIntro, isFalse);
    expect(c.read(guideControllerProvider).shouldShowCoach(GuideRole.customer), isFalse);

    await c.read(guideControllerProvider.notifier).load();
    final s = c.read(guideControllerProvider);
    expect(s.shouldShowIntro, isTrue);
    expect(s.shouldShowCoach(GuideRole.customer), isTrue);
    expect(s.shouldShowCoach(GuideRole.merchant), isTrue);
  });

  test('bayraklar yazılır ve yeni açılışta okunur', () async {
    final c = container();
    final guide = c.read(guideControllerProvider.notifier);
    await guide.load();
    await guide.markIntroSeen();
    await guide.markCoachSeen(GuideRole.merchant);

    expect(c.read(guideControllerProvider).shouldShowIntro, isFalse);
    expect(storage.flags, {GuideController.introSeenKey: true, GuideController.coachMerchantSeenKey: true});

    final c2 = container();
    await c2.read(guideControllerProvider.notifier).load();
    final s = c2.read(guideControllerProvider);
    expect(s.introSeen, isTrue);
    expect(s.coachMerchantSeen, isTrue);
    expect(s.shouldShowCoach(GuideRole.merchant), isFalse);
    expect(s.shouldShowCoach(GuideRole.customer), isTrue);
  });

  test('reset üç bayrağı siler', () async {
    final c = container();
    final guide = c.read(guideControllerProvider.notifier);
    await guide.load();
    await guide.markIntroSeen();
    await guide.markCoachSeen(GuideRole.customer);
    await guide.markCoachSeen(GuideRole.merchant);
    expect(storage.flags, hasLength(3));

    await guide.reset();
    expect(storage.flags, isEmpty);
    final s = c.read(guideControllerProvider);
    expect(s.shouldShowIntro, isTrue);
    expect(s.shouldShowCoach(GuideRole.customer), isTrue);
    expect(s.shouldShowCoach(GuideRole.merchant), isTrue);
  });
}
