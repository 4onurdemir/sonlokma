import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../config/app_info.dart';

/// Marka logosu: dönen üç ok + servis kapaklı tabak.
///
/// Geometri `hackathon/marka/logo/gun-sonu-logo.svg` ile birebir (1024×1024 viewBox). Statik hâl = kapalı kapak.
/// `animated: true` → [GunSonuLoader] ile aynı döngü.
///
/// ```dart
/// const GunSonuLogo(size: 120)               // statik
/// const GunSonuLogo(size: 120, animated: true)
/// ```
class GunSonuLogo extends StatelessWidget {
  const GunSonuLogo({super.key, this.size = 96, this.animated = false, this.semanticLabel});

  final double size;
  final bool animated;

  /// Verilmezse uygulamanın görünen adı ([AppInfo.name]).
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final semanticLabel = this.semanticLabel ?? AppInfo.name;
    if (animated) return GunSonuLoader(size: size, semanticLabel: semanticLabel);
    return Semantics(
      label: semanticLabel,
      image: true,
      child: SizedBox.square(
        dimension: size,
        child: const CustomPaint(painter: _GunSonuPainter()),
      ),
    );
  }
}

/// Yükleme göstergesi (CircularProgressIndicator yerine). Sonsuz döngü:
/// oklar 1,6 sn'de bir tur döner; kapak 2,4 sn'lik döngüde açılır (easeOutBack), ışık çizgileri sırayla parlar,
/// tabakta buhar/ışıltı görünür, kapak kapanır (easeInOutCubic).
///
/// ```dart
/// const Center(child: GunSonuLoader())       // 48 px
/// const GunSonuLoader(size: 96)
/// ```
class GunSonuLoader extends StatefulWidget {
  const GunSonuLoader({super.key, this.size = 48, this.semanticLabel = 'Yükleniyor'});

  final double size;
  final String semanticLabel;

  @override
  State<GunSonuLoader> createState() => _GunSonuLoaderState();
}

/// Ticker, `TickerProviderStateMixin` sayesinde `TickerMode` kapalıyken (görünmeyen sekme/rota) susturulur;
/// çizim `RepaintBoundary` içinde, controller `dispose`'da kapanır.
class _GunSonuLoaderState extends State<GunSonuLoader> with SingleTickerProviderStateMixin {
  /// 4,8 sn = 2 kapak döngüsü (2,4 sn) = 3 ok turu (1,6 sn) → tek controller ile kesintisiz tekrar.
  late final AnimationController _c = AnimationController(vsync: this, duration: _GunSonuPainter.master)..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return Semantics(
      label: widget.semanticLabel,
      image: true,
      child: SizedBox.square(
        dimension: widget.size,
        child: RepaintBoundary(
          child: CustomPaint(
            painter: _GunSonuPainter(animation: _c, reduceMotion: reduceMotion),
          ),
        ),
      ),
    );
  }
}

/// Logo renkleri: kaynak logodan ölçüldü ve SVG ile aynı (AppColors'ta birebir karşılıkları yok).
abstract final class _C {
  static const arrow = Color(0xFF9C603A);
  static const domeA = Color(0xFFC47E4D);
  static const domeB = Color(0xFFBE7646);
  static const domeC = Color(0xFF9A532E);
  static const knob = Color(0xFF8B4528);
  static const rim = Color(0xFF86442A);
  static const cream = Color(0xFFFCE9DA);
  static const base = Color(0xFFD3A47E);
  static const ray = Color(0xFFC18350);
  static const rayHi = Color(0xFFF4B97E);
  static const highlight = Color(0xFFFDE8D4);
  static const steam = Color(0xFFCF925E);
  static const spark = Color(0xFFF0B07A);
}

class _GunSonuPainter extends CustomPainter {
  const _GunSonuPainter({this.animation, this.reduceMotion = false}) : super(repaint: animation);

  final Animation<double>? animation;
  final bool reduceMotion;

  static const master = Duration(milliseconds: 4800);
  static const _cycleMs = 2400.0;

  // ---- geometri (1024 birim) ----
  static const _center = Offset(512, 512);
  static const _lidPivot = Offset(512, 369); // tutamak merkezi
  static const _lidLift = -62.0;
  static const _lidTilt = 14 * math.pi / 180;

  /// Tek ok (diğerleri 120° döndürülür). 0=moveTo 1=lineTo 2=quadTo 3=cubicTo 4=close.
  static const _arrowData = <double>[
    0,
    206.2,
    289.8,
    3,
    211.2,
    283,
    225.4,
    262.1,
    236.3,
    249.1,
    3,
    247.1,
    236.1,
    258.8,
    223.6,
    271.2,
    211.8,
    3,
    283.7,
    200.1,
    296.8,
    188.6,
    310.8,
    178.5,
    3,
    324.9,
    168.5,
    340,
    159.5,
    355.5,
    151.6,
    3,
    371.1,
    143.7,
    387.4,
    136.9,
    404,
    131.2,
    3,
    420.6,
    125.5,
    437.8,
    120.6,
    455.2,
    117.5,
    3,
    472.5,
    114.4,
    490.4,
    112.8,
    508.1,
    112.4,
    3,
    525.7,
    112,
    543.7,
    112.8,
    561.2,
    115.1,
    3,
    578.7,
    117.4,
    596.3,
    121.1,
    613.2,
    126.2,
    3,
    630.1,
    131.3,
    646.8,
    137.8,
    662.5,
    145.6,
    3,
    678.2,
    153.5,
    693.1,
    163.2,
    707.3,
    173.3,
    3,
    721.5,
    183.3,
    735.1,
    194.3,
    747.7,
    206,
    3,
    760.2,
    217.7,
    776.8,
    237.3,
    782.6,
    243.6,
    1,
    812.6,
    226.6,
    2,
    826.5,
    218.7,
    823.7,
    234.5,
    1,
    805.5,
    337.8,
    2,
    803.2,
    350.6,
    791,
    346.3,
    1,
    687.5,
    310.5,
    2,
    673.3,
    305.5,
    686.4,
    298.1,
    1,
    716.4,
    281.1,
    3,
    712,
    276,
    699.3,
    260.2,
    689.8,
    250.1,
    3,
    680.3,
    240,
    670.2,
    229.9,
    659.3,
    220.6,
    3,
    648.4,
    211.3,
    636.9,
    201.7,
    624.4,
    194.1,
    3,
    612,
    186.4,
    598.4,
    179.9,
    584.5,
    174.6,
    3,
    570.6,
    169.4,
    556,
    165.3,
    541.2,
    162.4,
    3,
    526.5,
    159.6,
    511.2,
    157.9,
    496.1,
    157.5,
    3,
    481,
    157.2,
    465.6,
    158.4,
    450.6,
    160.5,
    3,
    435.5,
    162.6,
    420.5,
    166.1,
    405.8,
    170.2,
    3,
    391.1,
    174.4,
    376.5,
    179.5,
    362.5,
    185.5,
    3,
    348.4,
    191.5,
    334.5,
    198.5,
    321.3,
    206.3,
    3,
    308,
    214,
    295.1,
    222.7,
    282.9,
    232.2,
    3,
    270.8,
    241.7,
    259.2,
    252.1,
    248.4,
    263.2,
    3,
    237.6,
    274.3,
    223.3,
    292.7,
    218.3,
    298.6,
    3,
    212.4,
    306.7,
    200.3,
    297.9,
    206.2,
    289.8,
    4,
  ];

  /// Işık çizgileri: alt uç (x, y), açı (derece), uzunluk.
  static const _rays = <(double, double, double, double)>[
    (450, 314, -39.3, 56.9),
    (512, 291, 0, 62),
    (574, 314, 39.3, 56.9),
  ];
  static const _steam = <(double, double)>[(298, 640), (350, 646), (402, 640)];
  static const _sparks = <(double, double, double)>[(258, 594, 26), (452, 618, 18)];

  static final Path _arrow = _buildPath(_arrowData);
  static final Path _dome = Path()
    ..moveTo(271, 630)
    ..cubicTo(287, 525, 364, 409, 512, 409)
    ..cubicTo(660, 409, 737, 525, 753, 630)
    ..close();
  static final Path _plate = Path()
    ..moveTo(231, 652)
    ..lineTo(793, 652)
    ..cubicTo(795, 672, 760, 700, 512, 705)
    ..cubicTo(264, 700, 229, 672, 231, 652)
    ..close();
  static final Path _base = Path()
    ..moveTo(298, 689)
    ..lineTo(726, 689)
    ..cubicTo(716, 712, 690, 741, 640, 741)
    ..lineTo(384, 741)
    ..cubicTo(334, 741, 308, 712, 298, 689)
    ..close();
  static final Path _highlight = Path()
    ..moveTo(476, 448)
    ..quadraticBezierTo(390, 470, 348, 562);
  static final ui.Gradient _domeShader = ui.Gradient.linear(
    const Offset(357.8, 435.5),
    const Offset(714.4, 603.5),
    const [_C.domeA, _C.domeB, _C.domeC],
    const [0, .45, 1],
  );

  static Path _buildPath(List<double> d) {
    final p = Path();
    var i = 0;
    while (i < d.length) {
      switch (d[i++].toInt()) {
        case 0:
          p.moveTo(d[i], d[i + 1]);
          i += 2;
        case 1:
          p.lineTo(d[i], d[i + 1]);
          i += 2;
        case 2:
          p.quadraticBezierTo(d[i], d[i + 1], d[i + 2], d[i + 3]);
          i += 4;
        case 3:
          p.cubicTo(d[i], d[i + 1], d[i + 2], d[i + 3], d[i + 4], d[i + 5]);
          i += 6;
        default:
          p.close();
      }
    }
    return p;
  }

  static Path _sparkPath(double x, double y, double s) {
    final w = s * .28 * .35;
    return Path()
      ..moveTo(x, y - s)
      ..quadraticBezierTo(x + w, y - w, x + s, y)
      ..quadraticBezierTo(x + w, y + w, x, y + s)
      ..quadraticBezierTo(x - w, y + w, x - s, y)
      ..quadraticBezierTo(x - w, y - w, x, y - s)
      ..close();
  }

  // ---- zaman çizelgesi (CSS @keyframes ile aynı; p = 2,4 sn döngüde 0..1) ----
  static double _seg(double p, double a, double b, Curve c) => c.transform(((p - a) / (b - a)).clamp(0.0, 1.0));
  static double _lerp(double a, double b, double t) => a + (b - a) * t;

  /// Kapak: (açıklık 0..1, ek yukarı kayma, ek dönüş derecesi) — kapanış sonrası küçük sekme dahil.
  static (double, double, double) _lid(double p) {
    if (p < .12) return (0, 0, 0);
    if (p < .36) return (_seg(p, .12, .36, Curves.easeOutBack), 0, 0);
    if (p < .66) return (1, 0, 0);
    if (p < .86) return (1 - _seg(p, .66, .86, Curves.easeInOutCubic), 0, 0);
    if (p < .91) {
      final b = _seg(p, .86, .91, Curves.easeOut);
      return (0, -9 * b, 1.5 * b);
    }
    if (p < .96) {
      final b = 1 - _seg(p, .91, .96, Curves.easeIn);
      return (0, -9 * b, 1.5 * b);
    }
    return (0, 0, 0);
  }

  /// Işık çizgisi parlaması: 0..1 (0 = normal, 1 = en uzun/en parlak).
  static double _ray(double p) {
    if (p < .34 || p >= .56) return 0;
    if (p < .44) return _seg(p, .34, .44, Curves.ease);
    return 1 - _seg(p, .44, .56, Curves.ease);
  }

  /// Buhar: (opaklık, dikey kayma).
  static (double, double) _steamAt(double p) {
    final dy = p < .34 ? 12.0 : (p < .70 ? _lerp(12, -22, _seg(p, .34, .70, Curves.ease)) : -22.0);
    final double op;
    if (p < .34 || p >= .70) {
      op = 0;
    } else if (p < .46) {
      op = _seg(p, .34, .46, Curves.ease);
    } else {
      op = 1 - _seg(p, .46, .70, Curves.ease);
    }
    return (op, dy);
  }

  /// Işıltı: (ölçek, dönüş derecesi).
  static (double, double) _sparkAt(double p) {
    if (p < .40 || p >= .66) return (0, 0);
    if (p < .50) {
      final t = _seg(p, .40, .50, Curves.ease);
      return (_lerp(0, 1.15, t), _lerp(0, 30, t));
    }
    if (p < .58) {
      final t = _seg(p, .50, .58, Curves.ease);
      return (_lerp(1.15, .9, t), _lerp(30, 40, t));
    }
    final t = _seg(p, .58, .66, Curves.ease);
    return (_lerp(.9, 0, t), _lerp(40, 60, t));
  }

  static double _phase(double ms, double delayMs) => ((ms - delayMs) % _cycleMs) / _cycleMs;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 1024, size.height / 1024);

    final anim = animation;
    final ms = anim == null ? 0.0 : anim.value * master.inMilliseconds;
    final lidOn = anim != null && !reduceMotion;
    final p = _phase(ms, 0);
    final fill = Paint()..isAntiAlias = true;

    // Oklar: 1,6 sn/tur, saat yönünde.
    final spin = anim == null ? 0.0 : (ms / (reduceMotion ? 4000 : 1600)) % 1 * 2 * math.pi;
    canvas.save();
    _rotateAround(canvas, _center, spin);
    fill.color = _C.arrow;
    for (var i = 0; i < 3; i++) {
      if (i > 0) _rotateAround(canvas, _center, 2 * math.pi / 3);
      canvas.drawPath(_arrow, fill);
    }
    canvas.restore();

    // Tabak.
    canvas.drawPath(_base, fill..color = _C.base);
    canvas.drawPath(_plate, fill..color = _C.cream);

    if (lidOn) {
      // Buhar ve ışıltı (kapak üstlerini örter).
      final stroke = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 14
        ..strokeCap = StrokeCap.round;
      for (var i = 0; i < _steam.length; i++) {
        final (op, dy) = _steamAt(_phase(ms, 120.0 * i));
        if (op <= 0) continue;
        final (x, y0) = _steam[i];
        final y = y0 + dy;
        final path = Path()
          ..moveTo(x, y)
          ..cubicTo(x - 11, y - 11, x + 11, y - 22, x, y - 33)
          ..cubicTo(x - 11, y - 44, x + 11, y - 55, x, y - 66);
        canvas.drawPath(path, stroke..color = _C.steam.withValues(alpha: op));
      }
      for (var i = 0; i < _sparks.length; i++) {
        final (sc, deg) = _sparkAt(_phase(ms, 180.0 * i));
        if (sc <= 0) continue;
        final (x, y, s) = _sparks[i];
        canvas.save();
        canvas.translate(x, y);
        canvas.rotate(deg * math.pi / 180);
        canvas.scale(sc);
        canvas.translate(-x, -y);
        canvas.drawPath(_sparkPath(x, y, s), fill..color = _C.spark);
        canvas.restore();
      }
    }

    // Kapak (tutamak, kubbe, parlama, alt çizgi, ışık çizgileri) — tutamak merkezinden kalkıp eğilir.
    canvas.save();
    if (lidOn) {
      final (k, dy, deg) = _lid(p);
      canvas.translate(_lidPivot.dx, _lidPivot.dy + _lidLift * k + dy);
      canvas.rotate(_lidTilt * k + deg * math.pi / 180);
      canvas.translate(-_lidPivot.dx, -_lidPivot.dy);
    }
    fill.color = _C.knob;
    canvas.drawRRect(RRect.fromRectXY(const Rect.fromLTWH(455, 344, 114, 50), 40, 25), fill);
    canvas.drawRect(const Rect.fromLTWH(486, 386, 52, 28), fill);
    canvas.drawPath(_dome, Paint()..shader = _domeShader);
    canvas.drawPath(
      _highlight,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 22
        ..strokeCap = StrokeCap.round
        ..color = _C.highlight,
    );
    canvas.drawRRect(RRect.fromRectXY(const Rect.fromLTWH(231, 626, 562, 27), 13.5, 13.5), fill..color = _C.rim);

    final rayPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 28
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < _rays.length; i++) {
      final (x, y, deg, len) = _rays[i];
      final f = lidOn ? _ray(_phase(ms, 100.0 * i)) : 0.0;
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(deg * math.pi / 180);
      canvas.scale(1, 1 + .3 * f);
      canvas.drawLine(Offset.zero, Offset(0, -len), rayPaint..color = Color.lerp(_C.ray, _C.rayHi, f)!);
      canvas.restore();
    }
    canvas.restore();

    canvas.restore();
  }

  static void _rotateAround(Canvas canvas, Offset o, double radians) {
    canvas.translate(o.dx, o.dy);
    canvas.rotate(radians);
    canvas.translate(-o.dx, -o.dy);
  }

  @override
  bool shouldRepaint(covariant _GunSonuPainter old) => old.animation != animation || old.reduceMotion != reduceMotion;
}
