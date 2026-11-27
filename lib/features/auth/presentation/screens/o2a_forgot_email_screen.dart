import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/api/api_exception.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/widgets.dart';
import '../../providers/auth_providers.dart';
import '../widgets/auth_page.dart';

/// O2.a Şifremi unuttum · e-posta. Yanıt her zaman aynı (hesap varlığı sızdırılmaz).
class O2aForgotEmailScreen extends ConsumerStatefulWidget {
  const O2aForgotEmailScreen({super.key});

  @override
  ConsumerState<O2aForgotEmailScreen> createState() => _O2aForgotEmailScreenState();
}

class _O2aForgotEmailScreenState extends ConsumerState<O2aForgotEmailScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  bool _loading = false;
  String? _emailError;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _emailError = null);
    if (!_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _loading = true);
    final email = _email.text.trim();
    try {
      final message = await ref.read(authControllerProvider.notifier).forgotPassword(email);
      if (!mounted) return;
      AppSnack.show(message);
      context.push(AppRoutes.forgotCodeFor(email));
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.field('email') != null) {
        setState(() => _emailError = e.field('email'));
      } else {
        AppSnack.show(e.message);
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthPage(
      showBack: true,
      children: [
        const IllustrationIcon(Icons.lock_reset_rounded),
        const AuthHeading(
          title: 'Şifreni sıfırla',
          subtitle: 'Hesabına bağlı e-posta adresini yaz. Sana 6 haneli bir sıfırlama kodu gönderelim.',
        ),
        Form(
          key: _form,
          child: AppTextField(
            label: 'E-posta',
            hint: 'ornek@eposta.com',
            controller: _email,
            autofocus: true,
            prefixIcon: Icons.mail_outline_rounded,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.send,
            autofillHints: const [AutofillHints.email],
            validator: Validators.email,
            errorText: _emailError,
            onSubmitted: (_) => _submit(),
          ),
        ),
        AppButton(label: 'Kod gönder', loading: _loading, onPressed: _submit),
        LinkText('Giriş ekranına dön', onTap: () => context.go(AppRoutes.login)),
      ],
    );
  }
}
