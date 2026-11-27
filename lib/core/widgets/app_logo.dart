import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Gün Sonu logosu (tasarımdaki `#logo` sembolü): kahve kare, batan güneş, ufuk çizgileri.
class AppLogo extends StatelessWidget {
  const AppLogo({super.key, this.size = 54});
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(painter: _LogoPainter()),
    );
  }
}

class _LogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 48;
    canvas.scale(s);
    final p = Paint()..isAntiAlias = true;

    final bg = RRect.fromRectAndRadius(const Rect.fromLTWH(0, 0, 48, 48), const Radius.circular(14));
    canvas.save();
    canvas.clipRRect(bg);
    canvas.drawRRect(bg, p..color = AppColors.primary);
    canvas.drawCircle(const Offset(24, 28), 11, p..color = AppColors.accent);
    canvas.drawRect(const Rect.fromLTWH(6, 28, 36, 14), p..color = AppColors.primary);
    canvas.restore();

    void bar(double x, double y, double w, double h, Color c) =>
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x, y, w, h), Radius.circular(h / 2)), p..color = c);
    bar(9, 27.2, 30, 2.6, AppColors.background);
    bar(14, 33, 20, 2.4, AppColors.secondary);
    bar(19, 38, 10, 2.4, AppColors.secondary.withValues(alpha: .7));

    final ray = Paint()
      ..color = AppColors.accent
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    canvas.drawLine(const Offset(24, 9.5), const Offset(24, 12.9), ray);
    canvas.drawLine(const Offset(12.8, 14.2), const Offset(15.1, 16.6), ray);
    canvas.drawLine(const Offset(35.2, 14.2), const Offset(32.9, 16.6), ray);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
