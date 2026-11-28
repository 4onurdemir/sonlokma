import 'package:url_launcher/url_launcher.dart';

import '../widgets/app_snackbar.dart';

/// Dış bağlantı (tel:, mailto:, harita) açar; açılamazsa sessiz kalmaz, "Açılamadı" der.
Future<void> openExternal(Uri uri, {LaunchMode mode = LaunchMode.platformDefault}) async {
  try {
    if (await launchUrl(uri, mode: mode)) return;
  } catch (_) {
    // Uygun uygulama yok / platform hatası: aşağıdaki bildirime düşer.
  }
  AppSnack.show('Açılamadı');
}
