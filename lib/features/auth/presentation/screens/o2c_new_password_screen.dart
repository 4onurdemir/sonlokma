import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/api/api_exception.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/widgets.dart';
import '../../providers/auth_providers.dart';
import '../widgets/auth_page.dart';

/// O2.c Şifremi unuttum · yeni şifre. Kaydedince O2'ye döner + Snackbar.
class O2cNewPasswordScreen extends ConsumerStatefulWidget {
  const O2cNewPasswordScreen({super.key, required this.email, required this.code});
  final String email;
  final String code;

  @override
  ConsumerState<O2cNewPasswordScreen> createState() => _O2cNewPasswordScreenState();
}

class _O2cNewPasswordScreenState extends ConsumerState<O2cNewPasswordScreen> {
  final _form = GlobalKey<FormState>();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  final _both = <TextEditingController>[];
  bool _loading = false;
  String? _error;
  Map<String, String> _fieldErrors = const {};

  @override
  void initState() {
    super.initState();
    _both.addAll([_password, _confirm]);
  }

  @override
  void dispose() {
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _error = null;
      _fieldErrors = const {};
    });
    if (!_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _loading = true);
    try {
      final message = await ref
          .read(authControllerProvider.notifier)
          .resetPassword(widget.email, widget.code, _password.text);
      if (!mounted) return;
      context.go(AppRoutes.login);
      AppSnack.show(message);
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.fieldErrors.containsKey('password')) {
        setState(() => _fieldErrors = e.fieldErrors);
      } else {
        setState(() => _error = e.field('code') ?? e.message);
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
        const AuthHeading(title: 'Yeni şifre belirle', subtitle: 'Bundan sonra bu şifreyle giriş yapacaksın.'),
        if (_error != null) NoteBox(variant: NoteVariant.error, text: _error!),
        Form(
          key: _form,
          child: AutofillGroup(
            child: Column(
              children: [
                AppTextField(
                  label: 'Yeni şifre',
                  controller: _password,
                  prefixIcon: Icons.lock_outline_rounded,
                  obscure: true,
                  autofocus: true,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.newPassword],
                  validator: Validators.newPassword,
                  errorText: _fieldErrors['password'],
                ),
                const SizedBox(height: 20),
                AppTextField(
                  label: 'Yeni şifre tekrar',
                  controller: _confirm,
                  prefixIcon: Icons.lock_outline_rounded,
                  obscure: true,
                  textInputAction: TextInputAction.done,
                  validator: Validators.confirmPassword(() => _password.text),
                  onSubmitted: (_) => _submit(),
                ),
              ],
            ),
          ),
        ),
        ListenableBuilder(
          listenable: Listenable.merge(_both),
          builder: (_, _) => PasswordChecklist(password: _password.text, confirm: _confirm.text),
        ),
        AppButton(label: 'Şifreyi kaydet', loading: _loading, onPressed: _submit),
      ],
    );
  }
}

/// Canlı şifre kuralları (.chk): "En az 8 karakter", "Şifreler aynı".
class PasswordChecklist extends StatelessWidget {
  const PasswordChecklist({super.key, required this.password, required this.confirm});
  final String password;
  final String confirm;

  @override
  Widget build(BuildContext context) {
    Widget row(bool ok, String text) => Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          Icon(
            ok ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
            size: 17,
            color: ok ? AppColors.ok : AppColors.mute,
          ),
          const SizedBox(width: 6),
          Text(
            text,
            style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: ok ? AppColors.ok : AppColors.mute),
          ),
        ],
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        row(password.length >= 8, 'En az 8 karakter'),
        row(password.isNotEmpty && password == confirm, 'Şifreler aynı'),
      ],
    );
  }
}
