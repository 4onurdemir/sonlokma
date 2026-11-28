import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../discover/presentation/widgets/listing_card.dart' show ListingPhoto;
import '../../data/customer_order.dart';

final kDateDots = DateFormat('dd.MM.yyyy');
final kDateTimeDots = DateFormat('dd.MM.yyyy HH:mm');

/// Müşteri sipariş durumu rozeti (M7 tasarımı: Teslim alındı yeşil, Gelmedin kırmızı, İade/İptal gri, İnceleniyor bakır).
AppBadge orderStatusBadge(CustomerOrder o) {
  final s = o.order.status;
  return AppBadge(
    s.label,
    variant: switch (s.value) {
      'paid' => BadgeVariant.warn,
      'delivered' => BadgeVariant.ok,
      'no_show' => BadgeVariant.error,
      'disputed' => BadgeVariant.secondary,
      _ => BadgeVariant.mute,
    },
  );
}

/// Sipariş fotoğrafı (ilan fotoğrafı ya da kategori yer tutucusu).
class OrderThumb extends StatelessWidget {
  const OrderThumb({super.key, required this.order, this.size = 60, this.radius = AppRadius.md});
  final CustomerOrder order;
  final double size;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final l = order.order.listing;
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: SizedBox(
        width: size,
        height: size,
        child: l == null
            ? Container(
                color: AppColors.accentSoft,
                child: Icon(Icons.restaurant_rounded, color: AppColors.heading, size: size * .45),
              )
            : ListingPhoto(listing: l, emojiSize: size * .5),
      ),
    );
  }
}

/// Puan yıldız dizesi: `★★★★☆`.
String starString(int score) => '${'★' * score.clamp(0, 5)}${'☆' * (5 - score.clamp(0, 5))}';
