import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/api/api_exception.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/widgets.dart';
import '../../providers/auth_providers.dart';
import '../widgets/legal_texts.dart';

/// O3 Kayıt: rol seçimi (Müşteriyim / Esnafım), form, KVKK onayı → O4.
class O3RegisterScreen extends ConsumerStatefulWidget {
  const O3RegisterScreen({super.key});

  @override
  ConsumerState<O3RegisterScreen> createState() => _O3RegisterScreenState();
}

class _O3RegisterScreenState extends ConsumerState<O3RegisterScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  String? _role;
  bool _terms = false;
  bool _loading = false;
  bool _submitted = false;
  Map<String, String> _fieldErrors = const {};

  @override
  void dispose() {
    for (final c in [_name, _email, _password, _confirm]) {
      c.dispose();
    }
    super.dispose();
  }

  String? get _roleError =>
      _fieldErrors['role'] ?? (_submitted && _role == null ? 'Devam etmek için müşteri ya da esnaf seç.' : null);
  String? get _termsError =>
      _fieldErrors['terms_accepted'] ?? (_submitted && !_terms ? 'Devam etmek için koşulları onayla.' : null);

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    setState(() {
      _submitted = true;
      _fieldErrors = const {};
    });
    final formOk = _form.currentState!.validate();
    if (!formOk || _role == null || !_terms) return;

    setState(() => _loading = true);
    try {
      final result = await ref
          .read(authControllerProvider.notifier)
          .register(
            RegisterInput(
              role: _role!,
              name: _name.text,
              email: _email.text,
              password: _password.text,
              termsAccepted: _terms,
            ),
          );
      if (!mounted) return;
      context.push(AppRoutes.verifyEmailFor(result.email, resendIn: result.resendAvailableIn));
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.fieldErrors.isNotEmpty) {
        setState(() => _fieldErrors = e.fieldErrors);
      } else {
        AppSnack.show(e.message);
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(AppSpacing.page, 12, AppSpacing.page, 24),
          child: Form(
            key: _form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Transform.translate(
                      offset: const Offset(-10, 0),
                      child: IconButton(
                        icon: const Icon(Icons.arrow_back_rounded),
                        tooltip: 'Geri',
                        onPressed: () => context.canPop() ? context.pop() : context.go(AppRoutes.login),
                      ),
                    ),
                    Text('Hesap oluştur', style: AppTextStyles.h1.copyWith(fontSize: 26)),
                  ],
                ),
                const SizedBox(height: 14),
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: _RoleCard(
                          icon: Icons.shopping_bag_outlined,
                          title: 'Müşteriyim',
                          text: 'Yakınımdaki gün sonu yemeklerini ucuza almak istiyorum.',
                          selected: _role == AppRole.customer,
                          error: _roleError != null,
                          onTap: () => setState(() => _role = AppRole.customer),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _RoleCard(
                          icon: Icons.storefront_outlined,
                          title: 'Esnafım',
                          text: 'Dükkânımda kalan ürünleri satmak istiyorum.',
                          selected: _role == AppRole.merchant,
                          error: _roleError != null,
                          onTap: () => setState(() => _role = AppRole.merchant),
                        ),
                      ),
                    ],
                  ),
                ),
                if (_roleError != null) _InlineError(_roleError!),
                const SizedBox(height: 14),
                AutofillGroup(
                  child: Column(
                    children: [
                      AppTextField(
                        label: 'Ad soyad',
                        controller: _name,
                        textCapitalization: TextCapitalization.words,
                        textInputAction: TextInputAction.next,
                        autofillHints: const [AutofillHints.name],
                        validator: Validators.fullName,
                        errorText: _fieldErrors['name'],
                      ),
                      const SizedBox(height: 12),
                      AppTextField(
                        label: 'E-posta',
                        controller: _email,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        autofillHints: const [AutofillHints.email],
                        validator: Validators.email,
                        errorText: _fieldErrors['email'],
                      ),
                      const SizedBox(height: 12),
                      AppTextField(
                        label: 'Şifre',
                        controller: _password,
                        obscure: true,
                        textInputAction: TextInputAction.next,
                        autofillHints: const [AutofillHints.newPassword],
                        validator: Validators.newPassword,
                        errorText: _fieldErrors['password'],
                      ),
                      const SizedBox(height: 12),
                      AppTextField(
                        label: 'Şifre tekrar',
                        controller: _confirm,
                        obscure: true,
                        textInputAction: TextInputAction.done,
                        validator: Validators.confirmPassword(() => _password.text),
                        errorText: _fieldErrors['password_confirmation'],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                _TermsRow(
                  value: _terms,
                  error: _termsError != null,
                  onChanged: (v) => setState(() => _terms = v),
                  onOpenTerms: () => showLegalSheet(context, LegalDoc.terms),
                  onOpenKvkk: () => showLegalSheet(context, LegalDoc.kvkk),
                ),
                if (_termsError != null) _InlineError(_termsError!),
                const SizedBox(height: 14),
                AppButton(label: 'Kayıt ol', loading: _loading, onPressed: _submit),
                const SizedBox(height: 10),
                Center(
                  child: InkWell(
                    onTap: () => context.canPop() ? context.pop() : context.go(AppRoutes.login),
                    borderRadius: BorderRadius.circular(8),
                    child: Padding(
                      padding: const EdgeInsets.all(6),
                      child: Text.rich(
                        const TextSpan(
                          children: [
                            TextSpan(text: 'Zaten hesabın var mı? '),
                            TextSpan(text: 'Giriş yap', style: AppTextStyles.link),
                          ],
                        ),
                        style: AppTextStyles.small.copyWith(color: AppColors.mute),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RoleCard extends StatelessWidget {
  const _RoleCard({
    required this.icon,
    required this.title,
    required this.text,
    required this.selected,
    required this.error,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String text;
  final bool selected;
  final bool error;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final borderColor = selected ? AppColors.primary : (error ? AppColors.err : AppColors.line2);
    return Semantics(
      selected: selected,
      button: true,
      label: title,
      child: Material(
        color: selected ? AppColors.accentSoft : AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.card),
          side: BorderSide(color: borderColor, width: selected ? 2 : 1.5),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Stack(
            children: [
              Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: selected ? AppColors.primary : AppColors.muteSoft,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(icon, size: 22, color: selected ? Colors.white : AppColors.primary),
                    ),
                    const SizedBox(height: 5),
                    Text(title, style: AppTextStyles.h3.copyWith(fontSize: 16)),
                    const SizedBox(height: 5),
                    Text(text, style: AppTextStyles.tiny.copyWith(fontSize: 11.5, height: 1.35)),
                  ],
                ),
              ),
              if (selected)
                const Positioned(
                  right: 10,
                  top: 10,
                  child: Icon(Icons.check_circle_rounded, color: AppColors.primary, size: 22),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TermsRow extends StatelessWidget {
  const _TermsRow({
    required this.value,
    required this.error,
    required this.onChanged,
    required this.onOpenTerms,
    required this.onOpenKvkk,
  });

  final bool value;
  final bool error;
  final ValueChanged<bool> onChanged;
  final VoidCallback onOpenTerms;
  final VoidCallback onOpenKvkk;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => onChanged(!value),
      borderRadius: BorderRadius.circular(8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 24,
            height: 24,
            child: Checkbox(
              value: value,
              onChanged: (v) => onChanged(v ?? false),
              side: BorderSide(color: error ? AppColors.err : AppColors.checkboxBorder, width: 2),
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              visualDensity: VisualDensity.compact,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: 'Kullanım koşullarını',
                    style: AppTextStyles.link,
                    recognizer: TapGestureRecognizer()..onTap = onOpenTerms,
                  ),
                  const TextSpan(text: ' ve '),
                  TextSpan(
                    text: 'KVKK aydınlatma metnini',
                    style: AppTextStyles.link,
                    recognizer: TapGestureRecognizer()..onTap = onOpenKvkk,
                  ),
                  const TextSpan(text: ' okudum.'),
                ],
              ),
              style: AppTextStyles.small.copyWith(height: 1.45),
            ),
          ),
        ],
      ),
    );
  }
}

class _InlineError extends StatelessWidget {
  const _InlineError(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        children: [
          const Icon(Icons.error_rounded, size: 15, color: AppColors.err),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(color: AppColors.err, fontWeight: FontWeight.w600, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}
