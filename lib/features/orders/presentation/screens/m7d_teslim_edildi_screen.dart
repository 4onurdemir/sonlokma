import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/widgets.dart';
import '../../data/customer_order.dart';
import '../widgets/order_bits.dart';

/// M7.d Teslim edildi anı (tam ekran geçiş; M7.a yoklaması `delivered` görünce açar). Rota değil.
/// Sonuç: `true` → Puanla.
class M7dTeslimEdildiScreen extends StatelessWidget {
  const M7dTeslimEdildiScreen({super.key, required this.order});
  final CustomerOrder order;

  static Future<bool?> show(BuildContext context, CustomerOrder order) => Navigator.of(
    context,
    rootNavigator: true,
  ).push(MaterialPageRoute<bool>(fullscreenDialog: true, builder: (_) => M7dTeslimEdildiScreen(order: order)));

  @override
  Widget build(BuildContext context) {
    final o = order.order;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(AppSpacing.page, 60, AppSpacing.page, 16),
          child: Column(
            children: [
              SizedBox(
                width: 180,
                height: 150,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    const _Confetti(left: 10, top: 20, w: 10, h: 10, color: AppColors.accent, angle: .35),
                    const _Confetti(right: 16, top: 8, w: 8, h: 14, color: AppColors.secondary, angle: -.44),
                    const _Confetti(left: 30, bottom: 10, w: 12, h: 6, color: AppColors.ok, angle: -.17),
                    const _Confetti(right: 30, bottom: 18, w: 9, h: 9, color: AppColors.accent, circle: true),
                    const _Confetti(left: 4, top: 80, w: 7, h: 7, color: AppColors.secondary, circle: true),
                    Container(
                      width: 120,
                      height: 120,
                      decoration: const BoxDecoration(color: AppColors.accentSoft, shape: BoxShape.circle),
                      clipBehavior: Clip.antiAlias,
                      child: OrderThumb(order: order, size: 120, radius: 60),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              const Text('Afiyet olsun!\nTeslim aldın.', style: AppTextStyles.h1, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: AppColors.secondary,
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'BU SİPARİŞLE',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1,
                        color: Colors.white.withValues(alpha: .85),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Flexible(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: _SavedFigure(value: Fmt.money(o.savedAmount), label: 'tasarruf ettin'),
                          ),
                        ),
                        const SizedBox(width: 18),
                        Flexible(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: _SavedFigure(value: Fmt.kg(o.savedKg), label: 'yemek kurtardın'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const Spacer(),
              AppButton(label: 'Puanla', icon: Icons.star_rounded, onPressed: () => Navigator.of(context).pop(true)),
              const SizedBox(height: 8),
              AppButton.text(
                label: 'Sonra',
                size: AppButtonSize.large,
                onPressed: () => Navigator.of(context).pop(false),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}

class _SavedFigure extends StatelessWidget {
  const _SavedFigure({required this.value, required this.label});
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(value, style: AppTextStyles.h1.copyWith(color: Colors.white, fontSize: 30)),
      Text(label, style: TextStyle(fontSize: 12, color: Colors.white.withValues(alpha: .85))),
    ],
  );
}

/// Kutlama parçacığı (Stack içinde konumlu).
class _Confetti extends StatelessWidget {
  const _Confetti({
    this.left,
    this.right,
    this.top,
    this.bottom,
    required this.w,
    required this.h,
    required this.color,
    this.angle = 0,
    this.circle = false,
  });
  final double? left;
  final double? right;
  final double? top;
  final double? bottom;
  final double w;
  final double h;
  final Color color;
  final double angle;
  final bool circle;

  @override
  Widget build(BuildContext context) => Positioned(
    left: left,
    right: right,
    top: top,
    bottom: bottom,
    child: Transform.rotate(
      angle: angle,
      child: Container(
        width: w,
        height: h,
        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(circle ? w : 3)),
      ),
    ),
  );
}
