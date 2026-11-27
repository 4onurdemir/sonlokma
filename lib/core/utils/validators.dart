/// Form doğrulayıcıları; metinler şartnamedeki hata mesajlarıyla aynı.
abstract final class Validators {
  static final _email = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$');

  static String? email(String? v) {
    final s = v?.trim() ?? '';
    if (s.isEmpty || !_email.hasMatch(s)) return 'Geçerli bir e-posta adresi yaz.';
    return null;
  }

  static String? loginPassword(String? v) => (v == null || v.isEmpty) ? 'Şifreni yaz.' : null;

  static String? newPassword(String? v) {
    if (v == null || v.length < 8) return 'Şifre en az 8 karakter olmalı.';
    return null;
  }

  static String? Function(String?) confirmPassword(String Function() original) =>
      (v) => (v ?? '') != original() ? 'Şifreler aynı değil.' : null;

  static String? fullName(String? v) {
    final s = v?.trim() ?? '';
    if (s.length < 2) return 'Adını ve soyadını yaz.';
    if (s.length > 60) return 'Ad soyad en fazla 60 karakter olabilir.';
    return null;
  }

  static String? required(String? v, String message) => (v == null || v.trim().isEmpty) ? message : null;
}
