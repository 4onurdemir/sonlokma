import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/routes.dart';
import '../../../../core/mock/mock_data.dart';
import '../../../../core/widgets/widgets.dart';

/// M4 · İlan detayı — YER TUTUCU. Şartname: ekran-sartnamesi.md, tasarım: mobil-ekranlar.html #m4.
class M4IlanDetayScreen extends StatelessWidget {
  const M4IlanDetayScreen({super.key, required this.listingId});
  final String listingId;

  @override
  Widget build(BuildContext context) {
    return PlaceholderScreen(
      code: 'M4',
      title: 'İlan detayı',
      description: 'Foto, fiyat, teslim aralığı, alerjenler, esnaf kartı, Satın al.',
      showAppBar: true,
      actions: [
        AppButton(
          label: 'Satın al',
          size: AppButtonSize.small,
          expand: false,
          variant: AppButtonVariant.tonal,
          onPressed: () => context.push(AppRoutes.checkout(listingId)),
        ),
        AppButton(
          label: 'Esnaf profili',
          size: AppButtonSize.small,
          expand: false,
          variant: AppButtonVariant.tonal,
          onPressed: () => context.push(AppRoutes.business(MockIds.business)),
        ),
      ],
    );
  }
}
