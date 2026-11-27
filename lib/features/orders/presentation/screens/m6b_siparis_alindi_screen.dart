import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/routes.dart';
import '../../../../core/widgets/widgets.dart';

/// M6.b · Sipariş alındı — YER TUTUCU. Şartname: ekran-sartnamesi.md, tasarım: mobil-ekranlar.html #m6b.
class M6bSiparisAlindiScreen extends StatelessWidget {
  const M6bSiparisAlindiScreen({super.key, required this.orderId});
  final String orderId;

  @override
  Widget build(BuildContext context) {
    return PlaceholderScreen(
      code: 'M6.b',
      title: 'Sipariş alındı',
      description: 'Sipariş kodu, teslim aralığı, QR\'a git.',
      showAppBar: true,
      actions: [
        AppButton(
          label: 'Siparişe git',
          size: AppButtonSize.small,
          expand: false,
          variant: AppButtonVariant.tonal,
          onPressed: () => context.push(AppRoutes.order(orderId)),
        ),
      ],
    );
  }
}
