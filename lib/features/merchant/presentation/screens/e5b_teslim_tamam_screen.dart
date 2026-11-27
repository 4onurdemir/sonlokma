import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/routes.dart';
import '../../../../core/widgets/widgets.dart';

/// E5.b · Teslim tamam — YER TUTUCU. Şartname: ekran-sartnamesi.md, tasarım: mobil-ekranlar.html #e5b.
class E5bTeslimTamamScreen extends StatelessWidget {
  const E5bTeslimTamamScreen({super.key, required this.orderId});
  final String orderId;

  @override
  Widget build(BuildContext context) {
    return PlaceholderScreen(
      code: 'E5.b',
      title: 'Teslim tamam',
      description: 'Emanet serbest; müşteriyi puanla (E7).',
      showAppBar: true,
      actions: [
        AppButton(
          label: 'Müşteriyi puanla',
          size: AppButtonSize.small,
          expand: false,
          variant: AppButtonVariant.tonal,
          onPressed: () => context.push(AppRoutes.merchantRateCustomer(orderId)),
        ),
      ],
    );
  }
}
