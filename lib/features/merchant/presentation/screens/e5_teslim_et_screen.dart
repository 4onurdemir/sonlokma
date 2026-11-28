import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../../../core/api/api_exception.dart';
import '../../../../core/models/domain.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/location_service.dart';
import '../../../../core/widgets/widgets.dart';
import '../../providers/merchant_providers.dart';
import '../widgets/merchant_order_widgets.dart';
import '../widgets/merchant_widgets.dart';

enum _Mode { qr, code }

/// E5 · Teslim et: QR okut | Kod gir → `deliveries/verify` → E5.a sheet ("Teslim ettim" → `deliveries`) → E5.b.
/// Kamera yoksa/izin yoksa kod girişi tam çalışır.
class E5TeslimEtScreen extends ConsumerStatefulWidget {
  const E5TeslimEtScreen({super.key});

  @override
  ConsumerState<E5TeslimEtScreen> createState() => _E5TeslimEtScreenState();
}

class _E5TeslimEtScreenState extends ConsumerState<E5TeslimEtScreen> {
  _Mode _mode = _Mode.qr;
  final _code = TextEditingController();
  bool _busy = false;
  ApiException? _error;
  int _codeKey = 0;

  @override
  void initState() {
    super.initState();
    // E6.a/E6'dan sipariş seçili gelindiyse doğrudan kod girişi.
    if (ref.read(deliverPreselectProvider) != null) _mode = _Mode.code;
  }

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  void _setMode(_Mode m) {
    if (m == _mode) return;
    setState(() {
      _mode = m;
      _error = null;
    });
  }

  void _clearCode() {
    _code.clear();
    setState(() => _codeKey++);
  }

  Future<void> _verify({String? qrToken, String? pinCode}) async {
    if (_busy) return;
    final preselected = ref.read(deliverPreselectProvider);
    final orderId = pinCode != null ? preselected?.id : null;
    setState(() {
      _busy = true;
      _error = null;
    });
    final repo = ref.read(merchantRepositoryProvider);
    try {
      final order = await repo.verifyDelivery(qrToken: qrToken, pinCode: pinCode, orderId: orderId);
      if (!mounted) return;
      setState(() => _busy = false);
      HapticFeedback.mediumImpact();
      final delivered = await showDeliveryConfirmSheet(
        context,
        order: order,
        viaQr: qrToken != null,
        onConfirm: (containerOk) => repo.deliver(
          qrToken: qrToken,
          pinCode: pinCode,
          orderId: orderId ?? order.id,
          containerConfirmed: containerOk,
        ),
      );
      if (!mounted) return;
      if (delivered != null) {
        ref.read(deliverPreselectProvider.notifier).set(null);
        // Mod aynı kalır: kodla teslimden sonra QR'a dönmek, E5.b'nin altında kamerayı (ve izin penceresini) açıyordu.
        // Klavye E5.b'nin üstünde kalmasın: kutu yeniden kurulmaz (otomatik odak yok), odak bırakılır.
        _code.clear();
        FocusManager.instance.primaryFocus?.unfocus();
        refreshMerchantData(ref);
        context.push(AppRoutes.merchantDelivered(delivered.id));
      } else if (_mode == _Mode.code) {
        _clearCode();
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      final err = e.isNetwork ? ApiException(message: 'Teslim için internet gerekli.', code: e.code) : e;
      setState(() {
        _busy = false;
        _error = err;
      });
      if (_mode == _Mode.qr) {
        AppSnack.show(err.message);
      } else {
        _code.clear();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final pending = ref.watch(pendingMerchantOrderCountProvider).value ?? 0;
    final preselected = ref.watch(deliverPreselectProvider);
    final scannerEnabled = ref.watch(qrScannerEnabledProvider);

    final body = _mode == _Mode.qr
        ? _QrMode(
            pending: pending,
            scannerEnabled: scannerEnabled,
            paused: _busy,
            onDetect: (token) => _verify(qrToken: token),
            onModeChange: _setMode,
          )
        : _CodeMode(
            pending: pending,
            preselected: preselected,
            controller: _code,
            codeKey: _codeKey,
            error: _error,
            busy: _busy,
            onModeChange: _setMode,
            onClearPreselect: () => ref.read(deliverPreselectProvider.notifier).set(null),
            onTyping: () {
              if (_error != null) setState(() => _error = null);
            },
            onSubmit: (c) => _verify(pinCode: c),
          );

    return Stack(
      children: [
        body,
        if (_busy)
          const Positioned.fill(
            child: ColoredBox(
              color: AppColors.scrim,
              child: Center(child: GunSonuLoader()),
            ),
          ),
      ],
    );
  }
}

class _CodeMode extends StatelessWidget {
  const _CodeMode({
    required this.pending,
    required this.preselected,
    required this.controller,
    required this.codeKey,
    required this.error,
    required this.busy,
    required this.onModeChange,
    required this.onClearPreselect,
    required this.onTyping,
    required this.onSubmit,
  });

  final int pending;
  final MerchantOrder? preselected;
  final TextEditingController controller;
  final int codeKey;
  final ApiException? error;
  final bool busy;
  final ValueChanged<_Mode> onModeChange;
  final VoidCallback onClearPreselect;
  final VoidCallback onTyping;
  final ValueChanged<String> onSubmit;

  @override
  Widget build(BuildContext context) {
    final err = error;
    final left = asIntOrNull(err?.extra['attempts_left']);
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Text('Teslim et', style: AppTextStyles.h1.copyWith(fontSize: 24, fontWeight: FontWeight.w800)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(AppSpacing.page, 2, AppSpacing.page, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppSegment<_Mode>(
              options: const [
                (_Mode.qr, 'QR okut', Icons.qr_code_scanner_rounded),
                (_Mode.code, 'Kod gir', Icons.dialpad_rounded),
              ],
              value: _Mode.code,
              onChanged: onModeChange,
            ),
            if (preselected != null) ...[
              const SizedBox(height: 16),
              _PreselectedCard(order: preselected!, onClear: onClearPreselect),
            ],
            const SizedBox(height: 28),
            const Text(
              'Müşterinin uygulamasındaki 4 haneli kodu gir.',
              textAlign: TextAlign.center,
              style: AppTextStyles.bodyMute,
            ),
            const SizedBox(height: 20),
            CodeInput.four(
              key: ValueKey('code-$codeKey'),
              controller: controller,
              hasError: err != null,
              onChanged: (t) {
                if (t.isNotEmpty) onTyping();
              },
              onCompleted: onSubmit,
            ),
            if (err != null) ...[
              const SizedBox(height: 20),
              left != null
                  ? NoteBox(variant: NoteVariant.error, title: err.message, text: '$left deneme hakkın kaldı.')
                  : NoteBox(variant: NoteVariant.error, text: err.message),
            ],
            const SizedBox(height: 20),
            ListenableBuilder(
              listenable: controller,
              builder: (_, _) => AppButton(
                label: 'Doğrula',
                loading: busy,
                onPressed: controller.text.length == 4 ? () => onSubmit(controller.text) : null,
              ),
            ),
            const SizedBox(height: 20),
            Center(
              child: GestureDetector(
                onTap: () => context.go(AppRoutes.merchantOrders),
                child: Text('Bekleyen teslimler ($pending)', style: AppTextStyles.link.copyWith(fontSize: 13)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PreselectedCard extends StatelessWidget {
  const _PreselectedCard({required this.order, required this.onClear});
  final MerchantOrder order;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final window = orderWindow(order);
    return AppCard(
      padding: const EdgeInsets.fromLTRB(14, 10, 4, 10),
      child: Row(
        children: [
          CustomerAvatar(order.initials, size: 36),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${order.customerName} · #${order.order.publicCode}',
                  style: AppTextStyles.small.copyWith(fontWeight: FontWeight.w700),
                ),
                Text([orderLine(order), ?window].join(' · '), style: AppTextStyles.caption),
              ],
            ),
          ),
          IconButton(onPressed: onClear, icon: const Icon(Icons.close_rounded, size: 20), tooltip: 'Seçimi kaldır'),
        ],
      ),
    );
  }
}

/// QR okut görünümü: tam ekran kamera, latte köşeli hedef, fener, alt kart.
class _QrMode extends ConsumerStatefulWidget {
  const _QrMode({
    required this.pending,
    required this.scannerEnabled,
    required this.paused,
    required this.onDetect,
    required this.onModeChange,
  });

  final int pending;
  final bool scannerEnabled;
  final bool paused;
  final ValueChanged<String> onDetect;
  final ValueChanged<_Mode> onModeChange;

  @override
  ConsumerState<_QrMode> createState() => _QrModeState();
}

class _QrModeState extends ConsumerState<_QrMode> with WidgetsBindingObserver {
  MobileScannerController? _controller;
  GoRouter? _router;
  bool _resumed = true;
  String? _last;
  DateTime _lastAt = DateTime.fromMillisecondsSinceEpoch(0);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (widget.scannerEnabled) {
      _controller = MobileScannerController(formats: const [BarcodeFormat.qrCode]);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Sekme değişince / E5.b açılınca kamera dursun, E5'e dönünce yeniden başlasın.
    final router = GoRouter.maybeOf(context);
    if (router != _router) {
      _router?.routerDelegate.removeListener(_syncCamera);
      _router = router;
      router?.routerDelegate.addListener(_syncCamera);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _resumed = state == AppLifecycleState.resumed;
    _syncCamera();
  }

  void _syncCamera() {
    final c = _controller;
    if (c == null || !mounted) return;
    final onScreen = _router == null || _router!.state.uri.path == AppRoutes.merchantDeliver;
    final want = _resumed && onScreen;
    if (want && !c.value.isRunning) {
      c.start().catchError((Object _) {});
    } else if (!want && c.value.isRunning) {
      c.stop().catchError((Object _) {});
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _router?.routerDelegate.removeListener(_syncCamera);
    _controller?.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    if (widget.paused) return;
    final value = capture.barcodes.map((b) => b.rawValue).whereType<String>().firstOrNull;
    if (value == null || value.isEmpty) return;
    // Aynı kodu art arda okumayı engelle (sheet kapandıktan sonra 3 sn).
    final now = DateTime.now();
    if (value == _last && now.difference(_lastAt) < const Duration(seconds: 3)) return;
    _last = value;
    _lastAt = now;
    widget.onDetect(value);
  }

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    final c = _controller;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(statusBarColor: Colors.transparent),
      child: ColoredBox(
        color: AppColors.ink,
        child: Stack(
          children: [
            Positioned.fill(
              child: c == null
                  ? _NoCamera(text: 'Bu cihazda kamera kullanılamıyor.', onCode: () => widget.onModeChange(_Mode.code))
                  : MobileScanner(
                      controller: c,
                      onDetect: _onDetect,
                      errorBuilder: (context, error) => error.errorCode == MobileScannerErrorCode.permissionDenied
                          ? _NoCamera(
                              text: 'QR okutmak için kamera izni gerekli.',
                              permission: true,
                              onCode: () => widget.onModeChange(_Mode.code),
                            )
                          : _NoCamera(text: 'Kamera açılamadı.', onCode: () => widget.onModeChange(_Mode.code)),
                    ),
            ),
            if (c != null) const Positioned.fill(child: IgnorePointer(child: _TargetFrame())),
            Positioned(
              left: AppSpacing.page,
              right: AppSpacing.page,
              top: top + 8,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Teslim et',
                          style: AppTextStyles.h1.copyWith(
                            color: Colors.white,
                            fontSize: 24,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      if (c != null)
                        ValueListenableBuilder(
                          valueListenable: c,
                          builder: (_, state, _) => IconButton(
                            tooltip: 'Fener',
                            style: IconButton.styleFrom(backgroundColor: Colors.white.withValues(alpha: .14)),
                            color: Colors.white,
                            onPressed: state.isRunning ? c.toggleTorch : null,
                            icon: Icon(
                              state.torchState == TorchState.on
                                  ? Icons.flashlight_off_rounded
                                  : Icons.flashlight_on_rounded,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  AppSegment<_Mode>(
                    dark: true,
                    options: const [
                      (_Mode.qr, 'QR okut', Icons.qr_code_scanner_rounded),
                      (_Mode.code, 'Kod gir', Icons.dialpad_rounded),
                    ],
                    value: _Mode.qr,
                    onChanged: widget.onModeChange,
                  ),
                ],
              ),
            ),
            Align(
              alignment: const Alignment(0, .42),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (c != null)
                    Text(
                      'QR kodu çerçeveye getir.',
                      style: AppTextStyles.bodyLg.copyWith(color: Colors.white, fontWeight: FontWeight.w700),
                    ),
                  const SizedBox(height: 12),
                  GestureDetector(
                    onTap: () => widget.onModeChange(_Mode.code),
                    child: Text(
                      'QR okunamıyor mu? Kodu elle gir.',
                      style: AppTextStyles.small.copyWith(color: AppColors.accent, fontWeight: FontWeight.w800),
                    ),
                  ),
                ],
              ),
            ),
            Positioned(
              left: AppSpacing.page,
              right: AppSpacing.page,
              bottom: 14,
              child: Material(
                color: AppColors.surface.withValues(alpha: .95),
                borderRadius: BorderRadius.circular(14),
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => context.go(AppRoutes.merchantOrders),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    child: Row(
                      children: [
                        const Icon(Icons.schedule_rounded, color: AppColors.warn),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Bekleyen teslimler (${widget.pending})',
                            style: AppTextStyles.small.copyWith(fontWeight: FontWeight.w700),
                          ),
                        ),
                        const Icon(Icons.chevron_right_rounded, color: AppColors.mute),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NoCamera extends ConsumerWidget {
  const _NoCamera({required this.text, required this.onCode, this.permission = false});
  final String text;
  final VoidCallback onCode;
  final bool permission;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              permission ? Icons.no_photography_outlined : Icons.videocam_off_outlined,
              size: 44,
              color: AppColors.accent,
            ),
            const SizedBox(height: 12),
            Text(
              text,
              textAlign: TextAlign.center,
              style: AppTextStyles.body.copyWith(color: Colors.white, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 16),
            AppButton(label: 'Kod ile devam et', expand: false, size: AppButtonSize.medium, onPressed: onCode),
            if (permission) ...[
              const SizedBox(height: 8),
              AppButton(
                label: 'Ayarları aç',
                icon: Icons.settings_rounded,
                variant: AppButtonVariant.tonal,
                expand: false,
                size: AppButtonSize.medium,
                onPressed: () => ref.read(locationServiceProvider).openAppSettings(),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _TargetFrame extends StatelessWidget {
  const _TargetFrame();

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: const Alignment(0, -.12),
      child: SizedBox(width: 224, height: 224, child: CustomPaint(painter: _CornersPainter())),
    );
  }
}

class _CornersPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    const len = 44.0, r = 16.0;
    final p = Paint()
      ..color = AppColors.accent
      ..strokeWidth = 5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final w = size.width, h = size.height;
    void corner(Offset a, Offset b, Offset c) {
      canvas.drawPath(
        Path()
          ..moveTo(a.dx, a.dy)
          ..arcToPoint(b, radius: const Radius.circular(r), clockwise: true)
          ..lineTo(c.dx, c.dy),
        p,
      );
    }

    // Sol üst, sağ üst, sağ alt, sol alt (her biri: dikey kol → yay → yatay kol).
    canvas.drawLine(const Offset(0, len), const Offset(0, r), p);
    corner(const Offset(0, r), const Offset(r, 0), const Offset(len, 0));
    canvas.drawLine(Offset(w - len, 0), Offset(w - r, 0), p);
    corner(Offset(w - r, 0), Offset(w, r), Offset(w, len));
    canvas.drawLine(Offset(w, h - len), Offset(w, h - r), p);
    corner(Offset(w, h - r), Offset(w - r, h), Offset(w - len, h));
    canvas.drawLine(Offset(len, h), Offset(r, h), p);
    corner(Offset(r, h), Offset(0, h - r), Offset(0, h - len));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ---------------------------------------------------------------------------
// E5.a Teslim onayı sheet'i
// ---------------------------------------------------------------------------

/// Doğrulanmış siparişi gösterir; "Teslim ettim" → [onConfirm] (kap getirildi mi). Teslim edilen siparişi döndürür.
Future<MerchantOrder?> showDeliveryConfirmSheet(
  BuildContext context, {
  required MerchantOrder order,
  required bool viaQr,
  required Future<MerchantOrder> Function(bool containerConfirmed) onConfirm,
}) {
  return showModalBottomSheet<MerchantOrder>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    useRootNavigator: true,
    builder: (_) => _DeliveryConfirmSheet(order: order, viaQr: viaQr, onConfirm: onConfirm),
  );
}

class _DeliveryConfirmSheet extends StatefulWidget {
  const _DeliveryConfirmSheet({required this.order, required this.viaQr, required this.onConfirm});
  final MerchantOrder order;
  final bool viaQr;
  final Future<MerchantOrder> Function(bool containerConfirmed) onConfirm;

  @override
  State<_DeliveryConfirmSheet> createState() => _DeliveryConfirmSheetState();
}

class _DeliveryConfirmSheetState extends State<_DeliveryConfirmSheet> {
  bool _containerOk = true;
  bool _loading = false;
  String? _error;

  Future<void> _confirm() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final delivered = await widget.onConfirm(_containerOk);
      if (mounted) Navigator.of(context).pop(delivered);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.isNetwork ? 'Teslim için internet gerekli.' : e.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final o = widget.order;
    final window = orderWindow(o);
    final checkedInAt = o.order.checkedInAt;
    return AppSheet(
      showClose: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              AppBadge(
                widget.viaQr ? 'QR doğrulandı' : 'Kod doğrulandı',
                variant: BadgeVariant.ok,
                big: true,
                icon: Icons.check_circle_rounded,
              ),
              const Spacer(),
              Text('#${o.order.publicCode}', style: AppTextStyles.caption.copyWith(fontWeight: FontWeight.w700)),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              CustomerAvatar(o.initials),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      o.customerName,
                      style: AppTextStyles.bodyLg.copyWith(fontWeight: FontWeight.w700, fontSize: 16),
                    ),
                    Text(
                      [if (window != null) 'Teslim $window', 'Ödenen ${Fmt.money(o.order.total)}'].join(' · '),
                      style: AppTextStyles.caption,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          OrderProductCard(order: o),
          if (checkedInAt != null || o.isCheckedIn) ...[
            const SizedBox(height: 12),
            NoteBox(
              variant: NoteVariant.ok,
              icon: Icons.where_to_vote_rounded,
              text: checkedInAt != null
                  ? 'Müşteri ${locativeTime(checkedInAt)} dükkânda olduğunu bildirdi.'
                  : 'Müşteri dükkânda olduğunu bildirdi.',
            ),
          ],
          const SizedBox(height: 12),
          if (o.order.bringsContainer) ...[
            NoteBox(
              icon: Icons.recycling_rounded,
              text: 'Müşteri kabını getirecek — ${Fmt.money(o.order.containerDiscount)} indirim uygulandı.',
            ),
            CheckboxListTile(
              key: const ValueKey('container-confirmed'),
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              value: _containerOk,
              onChanged: _loading ? null : (v) => setState(() => _containerOk = v ?? true),
              title: const Text('Müşteri kabını getirdi', style: AppTextStyles.small),
            ),
          ] else
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(color: AppColors.muteSoft, borderRadius: BorderRadius.circular(14)),
              child: Row(
                children: [
                  const Icon(Icons.recycling_rounded, size: 19, color: AppColors.mute),
                  const SizedBox(width: 10),
                  Text('Kap seçilmedi.', style: AppTextStyles.small.copyWith(color: AppColors.mute)),
                ],
              ),
            ),
          if (_error != null) ...[const SizedBox(height: 12), NoteBox(variant: NoteVariant.error, text: _error!)],
          const SizedBox(height: 14),
          AppButton(label: 'Teslim ettim', icon: Icons.check_rounded, loading: _loading, onPressed: _confirm),
          const SizedBox(height: 4),
          AppButton.text(label: 'Vazgeç', onPressed: _loading ? null : () => Navigator.of(context).pop()),
        ],
      ),
    );
  }
}
