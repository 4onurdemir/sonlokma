import 'package:flutter/material.dart';

import '../../../../core/widgets/widgets.dart';

/// E7 · Müşteriyi puanla — YER TUTUCU. Şartname: ekran-sartnamesi.md, tasarım: mobil-ekranlar.html #e7.
class E7MusteriyiPuanlaScreen extends StatelessWidget {
  const E7MusteriyiPuanlaScreen({super.key, required this.orderId});
  final String orderId;

  @override
  Widget build(BuildContext context) {
    return const PlaceholderScreen(
      code: 'E7',
      title: 'Müşteriyi puanla',
      description: 'Tasarımda sheet; istenirse sheet\'e çevrilebilir.',
      showAppBar: true,
    );
  }
}
