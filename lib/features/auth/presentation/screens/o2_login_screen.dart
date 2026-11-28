import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/api/api_exception.dart';
import '../../../../core/config/env.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/widgets.dart';
import '../../providers/auth_providers.dart';
import '../widgets/auth_page.dart';

/// O2 Giriş (+ hata hâli). Başarıda yönlendirmeyi router yapar; doğrulanmamış → O4, askıda → O6.
class O2LoginScreen extends ConsumerStatefulWidget {
  const O2LoginScreen({super.key});

  @override
  ConsumerState<O2LoginScreen> createState() => _O2LoginScreenState();
}

class _O2LoginScreenState extends ConsumerState<O2LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _loading = false;
  String? _formError; // form üstü kutu
  Map<String, String> _fieldErrors = const {};

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    setState(() {
      _formError = null;
      _fieldErrors = const {};
    });
    if (!_form.currentState!.validate()) return;
    setState(() => _loading = true);
    final email = _email.text.trim();
    try {
      await ref.read(authControllerProvider.notifier).login(email: email, password: _password.text);
      // Router oturum değişince ana ekrana götürür.
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.code == ApiErrorCode.emailNotVerified) {
        AppSnack.show(e.message);
        context.push(AppRoutes.verifyEmailFor(email, resendIn: (e.extra['resend_available_in'] as num?)?.toInt()));
      } else if (e.isBlocked) {
        // AuthController durumu güncelledi; router O6'ya götürür.
      } else if (e.isValidation && e.fieldErrors.isNotEmpty) {
        setState(() => _fieldErrors = e.fieldErrors);
      } else if (e.code == ApiErrorCode.invalidCredentials || e.statusCode == 422) {
        setState(() => _formError = e.message);
      } else {
        AppSnack.show(e.message);
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Misafir modunda Keşfet'in üstüne açılır: vazgeçen geri dönebilsin. Kök ekransa ok yok.
    final canPop = context.canPop();
    return AuthPage(
      showBack: canPop,
      topPadding: canPop ? 8 : 30,
      bottom: Column(
        children: [
          if (AppEnv.useMock) ...[
            const NoteBox(
              variant: NoteVariant.demo,
              title: 'Mock modu',
              text:
                  'musteri@gunsonu.test · esnaf@gunsonu.test · bekleyen@gunsonu.test · yeniesnaf@gunsonu.test · '
                  'askida@gunsonu.test — şifre 12345678, kod 123456',
            ),
            const SizedBox(height: 12),
          ],
          Text('Demo sürümünde giriş e-posta ile yapılır.', style: AppTextStyles.caption, textAlign: TextAlign.center),
        ],
      ),
      children: [
        // Açılıştaki (O1) animasyonlu logo; kendi katmanında boyanır, form yeniden boyanmaz.
        const Center(child: RepaintBoundary(child: GunSonuLogo(size: 88, animated: true))),
        const AuthHeading(title: 'Giriş yap', titleSize: 32, subtitle: 'Gün sonu yemeklerini kurtarmaya devam et.'),
        if (_formError != null)
          NoteBox(variant: NoteVariant.error, title: _formError, text: 'Bilgilerini kontrol edip tekrar dene.'),
        Form(
          key: _form,
          child: AutofillGroup(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppTextField(
                  label: 'E-posta',
                  hint: 'ornek@eposta.com',
                  controller: _email,
                  prefixIcon: Icons.mail_outline_rounded,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.email, AutofillHints.username],
                  validator: Validators.email,
                  errorText: _fieldErrors['email'],
                ),
                const SizedBox(height: 16),
                AppTextField(
                  label: 'Şifre',
                  hint: 'Şifren',
                  controller: _password,
                  prefixIcon: Icons.lock_outline_rounded,
                  obscure: true,
                  textInputAction: TextInputAction.done,
                  autofillHints: const [AutofillHints.password],
                  validator: Validators.loginPassword,
                  errorText: _fieldErrors['password'],
                  onSubmitted: (_) => _submit(),
                ),
                const SizedBox(height: 4),
                LinkText('Şifremi unuttum', align: Alignment.centerRight, onTap: () => context.push(AppRoutes.forgot)),
              ],
            ),
          ),
        ),
        AppButton(label: 'Giriş yap', loading: _loading, onPressed: _submit),
        AuthSwitchLink(text: 'Hesabın yok mu?', action: 'Kayıt ol', onTap: () => context.push(AppRoutes.register)),
      ],
    );
  }
}
