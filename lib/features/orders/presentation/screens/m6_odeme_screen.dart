import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/routes.dart';
import '../../../../core/mock/mock_data.dart';
import '../../../../core/widgets/widgets.dart';

/// M6 · Ödeme — YER TUTUCU. Şartname: ekran-sartnamesi.md, tasarım: mobil-ekranlar.html #m6.
class M6OdemeScreen extends StatelessWidget {
  const M6OdemeScreen({super.key, required this.listingId});
  final String listingId;

  @override
  Widget build(BuildContext context) {
    return PlaceholderScreen(
      code: 'M6',
      title: 'Ödeme',
      description: 'Sipariş özeti, kabını getir, M6.a kart formu (taklit), doğrulanıyor, M6.c başarısız.',
      showAppBar: true,
      actions: [
        AppButton(
          label: 'Öde (örnek)',
          size: AppButtonSize.small,
          expand: false,
          variant: AppButtonVariant.tonal,
          onPressed: () => context.push(AppRoutes.orderPlaced(MockIds.order)),
        ),
      ],
    );
  }
}
