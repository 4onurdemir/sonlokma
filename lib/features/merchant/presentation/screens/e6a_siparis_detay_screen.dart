import 'package:flutter/material.dart';

import '../../../../core/widgets/widgets.dart';

/// E6.a · Sipariş detayı — YER TUTUCU. Şartname: ekran-sartnamesi.md, tasarım: mobil-ekranlar.html #e6a.
class E6aSiparisDetayScreen extends StatelessWidget {
  const E6aSiparisDetayScreen({super.key, required this.orderId});
  final String orderId;

  @override
  Widget build(BuildContext context) {
    return const PlaceholderScreen(
      code: 'E6.a',
      title: 'Sipariş detayı',
      description: 'Emanet durumu, müşteri, tutar dökümü.',
      showAppBar: true,
    );
  }
}
