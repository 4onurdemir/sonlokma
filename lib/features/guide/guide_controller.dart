import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';

/// Coach mark turunun rolü (müşteri ve esnaf ayrı ayrı bir kez görür).
enum GuideRole { customer, merchant }

/// Rehberin "bir kez göster" durumu. [loaded] olmadan hiçbir şey gösterilmez (açılışta yanıp sönmesin).
class GuideState {
  const GuideState({
    this.loaded = false,
    this.introSeen = false,
    this.coachCustomerSeen = false,
    this.coachMerchantSeen = false,
  });

  final bool loaded;
  final bool introSeen;
  final bool coachCustomerSeen;
  final bool coachMerchantSeen;

  /// İlk açılış tanıtımı gösterilmeli mi (router redirect senkron okur).
  bool get shouldShowIntro => loaded && !introSeen;

  bool coachSeen(GuideRole role) => role == GuideRole.customer ? coachCustomerSeen : coachMerchantSeen;

  bool shouldShowCoach(GuideRole role) => loaded && !coachSeen(role);
}

/// Bayraklar güvenli depoda (`TokenStorage.readFlag/writeFlag`); durum bellekte, senkron okunur.
final guideControllerProvider = NotifierProvider<GuideController, GuideState>(GuideController.new);

class GuideController extends Notifier<GuideState> {
  static const introSeenKey = 'guide_intro_seen';
  static const coachCustomerSeenKey = 'guide_coach_customer_seen';
  static const coachMerchantSeenKey = 'guide_coach_merchant_seen';

  @override
  GuideState build() => const GuideState();

  /// Açılışta bir kez (ilk yönlendirmeden önce) çağrılır.
  Future<void> load() async {
    final storage = ref.read(tokenStorageProvider);
    final flags = await Future.wait([
      storage.readFlag(introSeenKey),
      storage.readFlag(coachCustomerSeenKey),
      storage.readFlag(coachMerchantSeenKey),
    ]);
    state = GuideState(loaded: true, introSeen: flags[0], coachCustomerSeen: flags[1], coachMerchantSeen: flags[2]);
  }

  Future<void> markIntroSeen() {
    state = _copy(introSeen: true);
    return _write(introSeenKey, true);
  }

  Future<void> markCoachSeen(GuideRole role) {
    final customer = role == GuideRole.customer;
    state = customer ? _copy(coachCustomerSeen: true) : _copy(coachMerchantSeen: true);
    return _write(customer ? coachCustomerSeenKey : coachMerchantSeenKey, true);
  }

  /// Ayarlar → "Rehberi tekrar göster": üç bayrağı siler.
  Future<void> reset() async {
    state = const GuideState(loaded: true);
    await _write(introSeenKey, false);
    await _write(coachCustomerSeenKey, false);
    await _write(coachMerchantSeenKey, false);
  }

  GuideState _copy({bool? introSeen, bool? coachCustomerSeen, bool? coachMerchantSeen}) => GuideState(
    loaded: true,
    introSeen: introSeen ?? state.introSeen,
    coachCustomerSeen: coachCustomerSeen ?? state.coachCustomerSeen,
    coachMerchantSeen: coachMerchantSeen ?? state.coachMerchantSeen,
  );

  Future<void> _write(String key, bool value) async {
    try {
      await ref.read(tokenStorageProvider).writeFlag(key, value);
    } catch (_) {
      // Depo yazılamadıysa bayrak bu oturumda bellekte geçerli kalır.
    }
  }
}
