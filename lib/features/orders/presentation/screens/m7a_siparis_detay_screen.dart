import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/routes.dart';
import '../../../../core/mock/mock_data.dart';
import '../../../../core/widgets/widgets.dart';

/// M7.a · Sipariş detayı — YER TUTUCU. Şartname: ekran-sartnamesi.md, tasarım: mobil-ekranlar.html #m7a.
class M7aSiparisDetayScreen extends StatelessWidget {
  const M7aSiparisDetayScreen({super.key, required this.orderId});
  final String orderId;

  @override
  Widget build(BuildContext context) {
    return PlaceholderScreen(
      code: 'M7.a',
      title: 'Sipariş detayı',
      description: 'QR (kilitli/aktif), 4 haneli kod, Dükkândayım (M7.b), iptal (M7.c), teslim anı (M7.d).',
      showAppBar: true,
      actions: [
        AppButton(
          label: 'Puanla',
          size: AppButtonSize.small,
          expand: false,
          variant: AppButtonVariant.tonal,
          onPressed: () => context.push(AppRoutes.rateOrder(orderId)),
        ),
        AppButton(
          label: 'Sorun bildir',
          size: AppButtonSize.small,
          expand: false,
          variant: AppButtonVariant.tonal,
          onPressed: () => context.push(AppRoutes.report(type: 'business', id: MockIds.business)),
        ),
      ],
    );
  }
}
