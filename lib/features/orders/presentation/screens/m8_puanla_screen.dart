import 'package:flutter/material.dart';

import '../../../../core/widgets/widgets.dart';

/// M8 · Puanla — YER TUTUCU. Şartname: ekran-sartnamesi.md, tasarım: mobil-ekranlar.html #m8.
class M8PuanlaScreen extends StatelessWidget {
  const M8PuanlaScreen({super.key, required this.orderId});
  final String orderId;

  @override
  Widget build(BuildContext context) {
    return const PlaceholderScreen(
      code: 'M8',
      title: 'Puanla',
      description: 'Yemek + esnaf yıldızı, yorum.',
      showAppBar: true,
    );
  }
}
