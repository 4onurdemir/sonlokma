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
  final _roleKey = GlobalKey();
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
    if (_role == null) {
      // Uyarı ekranın üstünde: klavye/kaydırma yüzünden gözden kaçmasın.
      final roleContext = _roleKey.currentContext;
      if (roleContext != null) {
        Scrollable.ensureVisible(roleContext, duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
      }
    }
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
    // Yığında geri gidilecek ekran yoksa ok görünmez (alttaki "Giriş yap" bağlantısı girişe götürür).
    final canPop = context.canPop();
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
                    if (canPop)
                      Transform.translate(
                        offset: const Offset(-10, 0),
                        child: IconButton(
                          icon: const Icon(Icons.arrow_back_rounded),
                          tooltip: 'Geri',
                          onPressed: () => context.pop(),
                        ),
                      ),
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text('Hesap oluştur', style: AppTextStyles.h1.copyWith(fontSize: 26)),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Column(
                  key: _roleKey,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('Nasıl kullanacaksın?', style: AppTextStyles.label),
                    const SizedBox(height: 8),
                    _RoleCard(
                      key: const Key('role-customer'),
                      icon: Icons.shopping_bag_rounded,
                      title: 'Müşteriyim',
                      text: 'Fırsatları bul, satın al',
                      selected: _role == AppRole.customer,
                      error: _roleError != null,
                      onTap: () => setState(() => _role = AppRole.customer),
                    ),
                    const SizedBox(height: 10),
                    _RoleCard(
                      key: const Key('role-merchant'),
                      icon: Icons.storefront_rounded,
                      title: 'Esnafım',
                      text: 'Ürünlerini ilan et, sat',
                      selected: _role == AppRole.merchant,
                      error: _roleError != null,
                      onTap: () => setState(() => _role = AppRole.merchant),
                    ),
                    if (_roleError != null) _InlineError(_roleError!),
                  ],
                ),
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
                        TextSpan(
                          children: [
                            const TextSpan(text: 'Zaten hesabın var mı? '),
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

/// Rol seçim kartı (tek seçimli): ikon + başlık + tek satır açıklama + sağda radyo işareti.
/// Seçilmemişken de kart olduğu bellidir (kenarlık + yüzey + boş halka); seçiliyken kalın kenarlık, dolgu, dolu onay.
class _RoleCard extends StatelessWidget {
  const _RoleCard({
    super.key,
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
    final borderColor = selected ? AppColors.heading : (error ? AppColors.err : AppColors.checkboxBorder);
    return Semantics(
      container: true,
      button: true,
      inMutuallyExclusiveGroup: true,
      checked: selected,
      selected: selected,
      label: '$title. $text',
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        color: selected ? AppColors.accentSoft : AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.card),
          side: BorderSide(color: borderColor, width: selected ? 2.5 : 1.5),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 64),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: selected ? AppColors.heading : AppColors.muteSoft,
                      borderRadius: BorderRadius.circular(AppRadius.md),
                    ),
                    child: Icon(icon, size: 24, color: selected ? AppColors.onHeading : AppColors.heading),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(title, style: AppTextStyles.h3.copyWith(fontSize: 16)),
                        const SizedBox(height: 2),
                        Text(
                          text,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.small.copyWith(color: selected ? AppColors.heading : AppColors.mute),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Icon(
                    selected ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
                    size: 26,
                    color: selected ? AppColors.heading : AppColors.checkboxBorder,
                  ),
                ],
              ),
            ),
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
          Icon(Icons.error_rounded, size: 15, color: AppColors.err),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              text,
              style: TextStyle(color: AppColors.err, fontWeight: FontWeight.w600, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}
