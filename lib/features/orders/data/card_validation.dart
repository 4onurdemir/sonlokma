import 'package:flutter/services.dart';

/// M6.a taklit kart formu: biçimleme + istemci doğrulaması (sunucu kuralının aynısı; Luhn yok).
abstract final class CardValidation {
  static String digits(String s) => s.replaceAll(RegExp(r'\D'), '');

  static String? holder(String v) => v.trim().isEmpty ? 'Kart üzerindeki adı yaz.' : null;

  static String? number(String v) => digits(v).length == 16 ? null : 'Kart numarası 16 haneli olmalı.';

  static String? cvc(String v) => RegExp(r'^\d{3}$').hasMatch(v.trim()) ? null : 'CVC 3 haneli olmalı.';

  static String? expiry(String v, {DateTime? now}) {
    final m = RegExp(r'^(\d{2})/(\d{2})$').firstMatch(v.trim());
    if (m == null) return 'Son kullanma tarihini AA/YY biçiminde yaz.';
    final month = int.parse(m.group(1)!);
    final year = 2000 + int.parse(m.group(2)!);
    if (month < 1 || month > 12) return 'Son kullanma tarihini AA/YY biçiminde yaz.';
    final n = now ?? DateTime.now();
    if (!n.isBefore(DateTime(year, month + 1))) return 'Kartın son kullanma tarihi geçmiş.';
    return null;
  }

  /// `4111 1111 1111 1111`
  static String groupNumber(String v) {
    final d = digits(v);
    final b = StringBuffer();
    for (var i = 0; i < d.length; i++) {
      if (i > 0 && i % 4 == 0) b.write(' ');
      b.write(d[i]);
    }
    return b.toString();
  }
}

/// Kart numarası: yalnız rakam, en çok 16, 4'lü grup.
class CardNumberFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    var d = CardValidation.digits(newValue.text);
    if (d.length > 16) d = d.substring(0, 16);
    final text = CardValidation.groupNumber(d);
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}

/// SKT: `AA/YY`.
class CardExpiryFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    var d = CardValidation.digits(newValue.text);
    if (d.length > 4) d = d.substring(0, 4);
    // Silerken "/" üzerinde takılmasın.
    final deleting = newValue.text.length < oldValue.text.length;
    String text;
    if (d.length > 2) {
      text = '${d.substring(0, 2)}/${d.substring(2)}';
    } else if (d.length == 2 && !deleting) {
      text = '$d/';
    } else {
      text = d;
    }
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}
