import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/routes.dart';
import '../../../../core/widgets/widgets.dart';

/// M5 · Esnaf profili — YER TUTUCU. Şartname: ekran-sartnamesi.md, tasarım: mobil-ekranlar.html #m5.
class M5EsnafProfilScreen extends StatelessWidget {
  const M5EsnafProfilScreen({super.key, required this.businessId});
  final String businessId;

  @override
  Widget build(BuildContext context) {
    return PlaceholderScreen(
      code: 'M5',
      title: 'Esnaf profili',
      description: 'Kapak, puan, aktif ilanlar, geçmiş satışlar, yorumlar, satıcı bilgileri.',
      showAppBar: true,
      actions: [
        AppButton(
          label: 'Raporla',
          size: AppButtonSize.small,
          expand: false,
          variant: AppButtonVariant.tonal,
          onPressed: () => context.push(AppRoutes.report(type: 'business', id: businessId)),
        ),
      ],
    );
  }
}
