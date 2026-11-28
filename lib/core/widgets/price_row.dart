import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../utils/formatters.dart';

/// Yeni fiyat (kalın, kahve) + eski fiyat üstü çizili + indirim yüzdesi rozeti.
/// Eski fiyat yoksa yalnız fiyat.
class PriceRow extends StatelessWidget {
  const PriceRow({
    super.key,
    required this.price,
    this.oldPrice,
    this.discountPercent,
    this.size = 18,
    this.showDiscount = true,
  });

  final double price;
  final double? oldPrice;
  final int? discountPercent;

  /// Yeni fiyat punto değeri (kart 18, detay 28).
  final double size;
  final bool showDiscount;

  @override
  Widget build(BuildContext context) {
    final percent =
        discountPercent ??
        ((oldPrice != null && oldPrice! > 0) ? (((oldPrice! - price) / oldPrice!) * 100).round() : null);
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 6,
      runSpacing: 2,
      children: [
        Text(Fmt.money(price), style: AppTextStyles.priceNew.copyWith(fontSize: size)),
        if (oldPrice != null)
          Text(Fmt.money(oldPrice!), style: AppTextStyles.priceOld.copyWith(fontSize: size >= 24 ? 14 : 12)),
        if (showDiscount && oldPrice != null && percent != null && percent > 0) DiscountTag(percent: percent),
      ],
    );
  }
}

/// `%50` rozeti (.off).
class DiscountTag extends StatelessWidget {
  const DiscountTag({super.key, required this.percent});
  final int percent;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
      decoration: BoxDecoration(color: AppColors.secondary, borderRadius: BorderRadius.circular(AppRadius.xs)),
      child: Text(
        Fmt.percent(percent),
        style: TextStyle(color: AppColors.onSecondary, fontWeight: FontWeight.w800, fontSize: 11),
      ),
    );
  }
}
