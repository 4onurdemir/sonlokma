import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../auth/providers/auth_providers.dart';
import '../guide_controller.dart';
import '../guide_keys.dart';
import 'coach_marks.dart';

/// Ana ekranı sarar (müşteri: M1 Keşfet, esnaf: E3) ve ipucu turunu bir kez başlatır.
///
/// Koşullar: rehber yüklendi ve tur görülmedi, [role] ile oturum açık (misafire gösterilmez), etkin rota
/// [location], üstte sheet/dialog/başka ekran yok. İlk kareden [delay] sonra denenir; koşullardan biri sonradan
/// sağlanırsa (giriş, Ayarlar'dan sıfırlama sonrası dönüş) yeniden denenir. Rota değişince ya da ekran
/// kapanınca açık tur kaldırılır.
class CoachTrigger extends ConsumerStatefulWidget {
  const CoachTrigger({super.key, required this.role, required this.location, required this.child});

  final GuideRole role;

  /// Turun gösterileceği rota (`AppRoutes.discover` / `AppRoutes.merchantHome`).
  final String location;
  final Widget child;

  /// Ekranın ilk verisi ve açılış geçişi otursun diye kısa bekleme.
  static const delay = Duration(milliseconds: 600);

  @override
  ConsumerState<CoachTrigger> createState() => _CoachTriggerState();
}

class _CoachTriggerState extends ConsumerState<CoachTrigger> {
  GoRouterDelegate? _delegate;
  Timer? _timer;
  bool _showing = false;

  @override
  void initState() {
    super.initState();
    _delegate = GoRouter.maybeOf(context)?.routerDelegate?..addListener(_onRouteChanged);
    _schedule();
  }

  @override
  void dispose() {
    _delegate?.removeListener(_onRouteChanged);
    _timer?.cancel();
    if (_showing) dismissCoachMarks();
    super.dispose();
  }

  bool get _eligible {
    if (!ref.read(guideControllerProvider).shouldShowCoach(widget.role)) return false;
    final session = ref.read(sessionProvider);
    if (session == null) return false;
    return widget.role == GuideRole.customer ? session.isCustomer : session.isMerchant;
  }

  /// En üstteki rota [CoachTrigger.location] mı (`push` ile açılan ekranlar dahil: `uri` onları göstermez).
  bool get _onLocation {
    final matches = _delegate?.currentConfiguration;
    return matches != null && matches.isNotEmpty && matches.last.matchedLocation == widget.location;
  }

  void _onRouteChanged() {
    if (_onLocation) {
      _schedule();
    } else {
      _timer?.cancel();
      if (_showing) dismissCoachMarks();
    }
  }

  void _schedule() {
    if (_showing || !_eligible) return;
    _timer?.cancel();
    _timer = Timer(CoachTrigger.delay, _tryShow);
  }

  Future<void> _tryShow() async {
    if (!mounted || _showing || !_eligible || !_onLocation) return;
    // Sekme yığınında üstte ekran/sheet ya da kökte sheet/dialog varken başlatma.
    if (ModalRoute.of(context)?.isCurrent == false) return;
    if (Navigator.of(context, rootNavigator: true).canPop()) return;

    _showing = true;
    final shown = await showCoachMarks(
      context,
      widget.role == GuideRole.customer ? customerCoachSteps() : merchantCoachSteps(),
    );
    _showing = false;
    if (shown && mounted) await ref.read(guideControllerProvider.notifier).markCoachSeen(widget.role);
  }

  @override
  Widget build(BuildContext context) {
    // Sonradan sağlanan koşullar: giriş yapıldı ya da rehber sıfırlandı/yüklendi.
    ref.listen(sessionProvider.select((s) => s?.user.id), (_, _) => _schedule());
    ref.listen(guideControllerProvider.select((g) => g.shouldShowCoach(widget.role)), (_, _) => _schedule());
    return widget.child;
  }
}
