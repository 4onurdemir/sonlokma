import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/location_service.dart';
import '../../../../core/widgets/widgets.dart';
import '../../providers/auth_providers.dart';

/// O5 Konum izni açıklaması. İzin verilse de verilmese de Keşfet'e (M1) gider; reddedilirse konumsuz mod.
/// Kalıcı reddedildiyse ana buton "Ayarlardan aç".
class O5LocationPermissionScreen extends ConsumerStatefulWidget {
  const O5LocationPermissionScreen({super.key});

  @override
  ConsumerState<O5LocationPermissionScreen> createState() => _O5LocationPermissionScreenState();
}

class _O5LocationPermissionScreenState extends ConsumerState<O5LocationPermissionScreen> with WidgetsBindingObserver {
  LocationAccess? _access;
  bool _busy = false;

  LocationService get _location => ref.read(locationServiceProvider);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // Ayarlardan dönünce durumu tazele.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refresh(continueIfGranted: true);
  }

  Future<void> _refresh({bool continueIfGranted = false}) async {
    final a = await _location.status();
    if (!mounted) return;
    setState(() => _access = a);
    if (continueIfGranted && a == LocationAccess.granted) _finish();
  }

  Future<void> _share() async {
    setState(() => _busy = true);
    try {
      switch (_access) {
        case LocationAccess.deniedForever:
          await _location.openAppSettings();
          return;
        case LocationAccess.serviceDisabled:
          await _location.openLocationSettings();
          return;
        default:
          final result = await _location.request();
          if (!mounted) return;
          setState(() => _access = result);
          if (result == LocationAccess.deniedForever || result == LocationAccess.serviceDisabled) return;
          _finish(); // izin verildi ya da reddedildi → M1 (konumsuz mod)
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _finish() async {
    ref.invalidate(currentPositionProvider);
    await ref.read(authControllerProvider.notifier).markLocationPrompted();
    if (mounted) context.go(AppRoutes.discover);
  }

  @override
  Widget build(BuildContext context) {
    final label = switch (_access) {
      LocationAccess.deniedForever => 'Ayarlardan aç',
      LocationAccess.serviceDisabled => 'Konum servisini aç',
      _ => 'Konumu paylaş',
    };
    final icon = _access == LocationAccess.deniedForever ? Icons.settings_rounded : Icons.my_location_rounded;

    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, c) => SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(AppSpacing.page, 36, AppSpacing.page, 24),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: c.maxHeight - 60),
              child: IntrinsicHeight(
                child: Column(
                  children: [
                    const _MapBadge(),
                    const SizedBox(height: 32),
                    const Text('Yakınındaki yemekleri görelim', style: AppTextStyles.h1, textAlign: TextAlign.center),
                    const SizedBox(height: 20),
                    const Text(
                      'Konumunu yalnızca çevrendeki ilanları göstermek, uzaklığı hesaplamak ve dükkândayken '
                      'teslim için check-in yapabilmen için kullanırız.',
                      style: AppTextStyles.bodyMute,
                      textAlign: TextAlign.center,
                    ),
                    if (_access == LocationAccess.deniedForever) ...[
                      const SizedBox(height: 16),
                      const NoteBox(
                        variant: NoteVariant.warn,
                        text: 'Konum izni kapalı. Ayarlar > İzinler > Konum bölümünden "Uygulamayı kullanırken" seç.',
                      ),
                    ],
                    const Spacer(),
                    const SizedBox(height: 20),
                    AppButton(label: label, icon: icon, loading: _busy, onPressed: _share),
                    const SizedBox(height: 8),
                    AppButton.text(label: 'Şimdi değil', onPressed: _busy ? null : _finish),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Tasarımdaki yuvarlak mini harita: kullanıcı noktası, yarıçap dairesi, iki esnaf pini.
class _MapBadge extends StatelessWidget {
  const _MapBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 210,
      height: 210,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: [BoxShadow(color: AppColors.accentSoft, spreadRadius: 10)],
      ),
      child: ClipOval(
        child: Stack(
          children: [
            Positioned.fill(child: CustomPaint(painter: _MiniMapPainter())),
            // yarıçap
            Positioned(
              left: 105 - 65,
              top: 109 - 65,
              child: Container(
                width: 130,
                height: 130,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.accent.withValues(alpha: .08),
                  border: Border.all(color: AppColors.primary.withValues(alpha: .45), width: 1.5),
                ),
              ),
            ),
            // kullanıcı
            Positioned(
              left: 105 - 10,
              top: 109 - 10,
              child: Container(
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  color: AppColors.user,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 3),
                  boxShadow: [
                    BoxShadow(color: AppColors.user.withValues(alpha: .16), spreadRadius: 12),
                    const BoxShadow(color: Color(0x4D000000), blurRadius: 6, offset: Offset(0, 2)),
                  ],
                ),
              ),
            ),
            const Positioned(left: 30, top: 44, child: _Pin(rating: '★ 4,8', count: 3)),
            const Positioned(left: 122, top: 118, child: _Pin(rating: '★ 4,6', count: 2)),
          ],
        ),
      ),
    );
  }
}

class _Pin extends StatelessWidget {
  const _Pin({required this.rating, required this.count});
  final String rating;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.fromLTRB(8, 3, 4, 3),
          decoration: BoxDecoration(
            color: AppColors.surface,
            border: Border.all(color: AppColors.primary, width: 1.5),
            borderRadius: BorderRadius.circular(12),
            boxShadow: const [BoxShadow(color: Color(0x382A1812), blurRadius: 8, offset: Offset(0, 3))],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                rating,
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppColors.primary),
              ),
              const SizedBox(width: 5),
              Container(
                constraints: const BoxConstraints(minWidth: 20),
                height: 20,
                padding: const EdgeInsets.symmetric(horizontal: 5),
                decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(8)),
                alignment: Alignment.center,
                child: Text(
                  '$count',
                  style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: Colors.white),
                ),
              ),
            ],
          ),
        ),
        Transform.translate(
          offset: const Offset(0, -6),
          child: Transform.rotate(
            angle: 0.785398,
            child: Container(
              width: 10,
              height: 10,
              decoration: const BoxDecoration(
                color: AppColors.surface,
                border: Border(
                  right: BorderSide(color: AppColors.primary, width: 1.5),
                  bottom: BorderSide(color: AppColors.primary, width: 1.5),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _MiniMapPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    canvas.drawRect(Offset.zero & size, Paint()..color = const Color(0xFFEFE6DA));
    // su
    final water = Path()
      ..moveTo(w * .86, 0)
      ..cubicTo(w * .9, h * .3, w * .82, h * .6, w * .9, h)
      ..lineTo(w, h)
      ..lineTo(w, 0)
      ..close();
    canvas.drawPath(water, Paint()..color = const Color(0xFFCFE1E6));
    // park
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(w * .08, h * .66, w * .26, h * .14), const Radius.circular(8)),
      Paint()..color = const Color(0xFFDCE5CB),
    );
    // bloklar
    final block = Paint()..color = const Color(0xFFE8DDCF);
    for (final r in const [
      Rect.fromLTWH(.05, .05, .2, .12),
      Rect.fromLTWH(.3, .05, .18, .12),
      Rect.fromLTWH(.55, .05, .22, .12),
      Rect.fromLTWH(.05, .25, .2, .16),
      Rect.fromLTWH(.3, .25, .18, .16),
      Rect.fromLTWH(.58, .3, .2, .14),
      Rect.fromLTWH(.3, .5, .14, .12),
      Rect.fromLTWH(.58, .52, .2, .12),
      Rect.fromLTWH(.4, .72, .2, .14),
      Rect.fromLTWH(.62, .74, .18, .12),
    ]) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(r.left * w, r.top * h, r.width * w, r.height * h),
          const Radius.circular(3),
        ),
        block,
      );
    }
    // yollar
    final road = Paint()
      ..color = const Color(0xFFFFFDF9)
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    canvas.drawLine(Offset(0, h * .2), Offset(w, h * .19), road..strokeWidth = 7);
    canvas.drawLine(Offset(0, h * .46), Offset(w, h * .47), road..strokeWidth = 8);
    canvas.drawLine(Offset(w * .27, 0), Offset(w * .26, h), road..strokeWidth = 6);
    canvas.drawLine(Offset(w * .52, 0), Offset(w * .55, h), road..strokeWidth = 7);
    // E-5
    final e5 = Path()
      ..moveTo(-10, h * .74)
      ..cubicTo(w * .3, h * .72, w * .6, h * .68, w + 10, h * .64);
    canvas.drawPath(
      e5,
      Paint()
        ..color = const Color(0xFFE2B97C)
        ..strokeWidth = 14
        ..style = PaintingStyle.stroke,
    );
    canvas.drawPath(
      e5,
      Paint()
        ..color = const Color(0xFFF4D7A6)
        ..strokeWidth = 10
        ..style = PaintingStyle.stroke,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
