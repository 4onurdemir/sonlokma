import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/widgets.dart';

/// Tek ipucu: [key] hedef widget'ın anahtarı; balonda [title] + tek cümle [body].
class CoachStep {
  const CoachStep({required this.key, required this.title, required this.body});

  final GlobalKey key;
  final String title;
  final String body;
}

/// Açık turu kapatan geri çağrı (aynı anda tek tur).
VoidCallback? _activeClose;

/// Açık ipucu turunu hemen kapatır; tur yoksa `false`. Geri tuşu (`AppBackButtonDispatcher`), rota/oturum
/// değişimi ve turu başlatan ekranın `dispose`'u çağırır.
bool dismissCoachMarks() {
  final close = _activeClose;
  if (close == null) return false;
  close();
  return true;
}

/// Hedefleri sırayla vurgulayan ipucu turu. Root `Overlay`'e tek `OverlayEntry` ekler (alt menünün de üstünde),
/// tur bitince/atlanınca ya da [dismissCoachMarks] ile kaldırır ve döner.
///
/// Hedefi o an ağaçta olmayan, boyutu sıfır ya da ekran dışındaki adım atlanır; geçerli adım yoksa (ya da başka
/// bir tur açıksa) hiçbir şey gösterilmez. Dönen `bool`: tur gösterildi mi (çağıran "görüldü" bayrağını buna
/// göre yazar).
Future<bool> showCoachMarks(BuildContext context, List<CoachStep> steps) {
  if (_activeClose != null) return Future.value(false);
  final overlay = Overlay.of(context, rootOverlay: true);
  final screen = Offset.zero & MediaQuery.sizeOf(context);
  final valid = [
    for (final s in steps)
      if (_targetRect(s.key, screen) != null) s,
  ];
  if (valid.isEmpty) return Future.value(false);

  final done = Completer<bool>();
  late final OverlayEntry entry;

  void close() {
    if (done.isCompleted) return;
    _activeClose = null;
    done.complete(true);
    entry.remove();
    entry.dispose();
  }

  entry = OverlayEntry(
    builder: (_) => _CoachOverlay(steps: valid, onClosed: close),
  );
  _activeClose = close;
  overlay.insert(entry);
  return done.future;
}

/// Hedefin ekran dikdörtgeni; ağaçta değilse, boyutu yoksa ya da [screen] dışındaysa `null`.
Rect? _targetRect(GlobalKey key, Rect screen) {
  final box = key.currentContext?.findRenderObject();
  if (box is! RenderBox || !box.attached || !box.hasSize || box.size.isEmpty) return null;
  final rect = box.localToGlobal(Offset.zero) & box.size;
  return rect.overlaps(screen) ? rect : null;
}

class _CoachOverlay extends StatefulWidget {
  const _CoachOverlay({required this.steps, required this.onClosed});

  final List<CoachStep> steps;
  final VoidCallback onClosed;

  @override
  State<_CoachOverlay> createState() => _CoachOverlayState();
}

class _CoachOverlayState extends State<_CoachOverlay> with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  static const _holePadding = 6.0;
  static const _gap = 12.0;

  late final AnimationController _fade = AnimationController(vsync: this, duration: const Duration(milliseconds: 180))
    ..forward();
  int _index = 0;
  bool _closing = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _fade.dispose();
    super.dispose();
  }

  /// Ekran döndü/boyut değişti: yerleşim bittikten sonra dikdörtgeni yeniden hesapla.
  @override
  void didChangeMetrics() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() {});
    });
  }

  Future<void> _close() async {
    if (_closing) return;
    _closing = true;
    await _fade.reverse();
    widget.onClosed();
  }

  /// Sonraki GEÇERLİ adıma geçer (arada hedefi kaybolan adım atlanır); kalmadıysa kapatır.
  void _next() {
    final screen = Offset.zero & MediaQuery.sizeOf(context);
    for (var i = _index + 1; i < widget.steps.length; i++) {
      if (_targetRect(widget.steps[i].key, screen) != null) {
        setState(() => _index = i);
        return;
      }
    }
    _close();
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final size = media.size;
    final step = widget.steps[_index];
    // Her çizimde (adım değişimi, dönme) yeniden ölçülür. Hedef kaybolduysa delik çizilmez.
    final rect = _targetRect(step.key, Offset.zero & size);
    final hole = rect == null
        ? null
        : RRect.fromRectAndRadius(rect.inflate(_holePadding), const Radius.circular(AppRadius.md));
    // Hedef üst yarıdaysa balon altında, alt yarıdaysa üstünde.
    final below = rect == null || rect.center.dy < size.height / 2;
    final isLast = _index == widget.steps.length - 1;

    return FadeTransition(
      opacity: _fade,
      child: Stack(
        children: [
          // Karartmaya dokunmak ilerletmez; alttaki ekrana da geçmez.
          Positioned.fill(
            child: BlockSemantics(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {},
                child: RepaintBoundary(
                  child: CustomPaint(
                    // Sheet perdesinden koyu: vurgulanan hedef net ayrışsın.
                    painter: _ScrimPainter(color: AppColors.scrim.withValues(alpha: .72), hole: hole),
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            left: AppSpacing.page,
            right: AppSpacing.page,
            top: below ? (rect == null ? size.height * 0.4 : rect.bottom + _holePadding + _gap) : media.padding.top + 8,
            bottom: below ? media.padding.bottom + 8 : size.height - rect.top + _holePadding + _gap,
            child: Align(
              alignment: below ? Alignment.topCenter : Alignment.bottomCenter,
              child: _Bubble(
                step: step,
                counter: '${_index + 1}/${widget.steps.length}',
                nextLabel: isLast ? 'Tamam' : 'İleri',
                onNext: _next,
                onSkip: _close,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({
    required this.step,
    required this.counter,
    required this.nextLabel,
    required this.onNext,
    required this.onSkip,
  });

  final CoachStep step;
  final String counter;
  final String nextLabel;
  final VoidCallback onNext;
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 400),
      child: Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.lg, AppSpacing.md, AppSpacing.md),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Dar yer + büyük yazıda metin kaydırılır, düğmeler görünür kalır.
              Flexible(
                child: SingleChildScrollView(
                  child: Semantics(
                    container: true,
                    liveRegion: true,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(step.title, style: AppTextStyles.h3),
                        const SizedBox(height: AppSpacing.xxs),
                        Text(step.body, style: AppTextStyles.body),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: [
                  Text(counter, style: AppTextStyles.caption),
                  const SizedBox(width: AppSpacing.sm),
                  // Dar ekran + büyük yazıda düğmeler alt satıra iner (taşma yok).
                  Expanded(
                    child: Wrap(
                      alignment: WrapAlignment.end,
                      spacing: AppSpacing.xs,
                      children: [
                        AppButton.text(label: 'Atla', size: AppButtonSize.small, expand: false, onPressed: onSkip),
                        AppButton(label: nextLabel, size: AppButtonSize.small, expand: false, onPressed: onNext),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Yarı saydam karartma; [hole] varsa hedefin çevresinde yuvarlatılmış boşluk bırakır.
class _ScrimPainter extends CustomPainter {
  const _ScrimPainter({required this.color, required this.hole});

  final Color color;
  final RRect? hole;

  @override
  void paint(Canvas canvas, Size size) {
    final full = Path()..addRect(Offset.zero & size);
    final hole = this.hole;
    final path = hole == null ? full : Path.combine(PathOperation.difference, full, Path()..addRRect(hole));
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_ScrimPainter old) => old.color != color || old.hole != hole;
}
