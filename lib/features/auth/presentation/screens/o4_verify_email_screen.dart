import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/api/api_exception.dart';
import '../../../../core/config/env.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/widgets.dart';
import '../../providers/auth_providers.dart';
import '../widgets/auth_page.dart';
import '../widgets/code_error_text.dart';
import '../widgets/resend_code_link.dart';

/// O4 E-posta doğrulama: 6 haneli kod, 6. hanede otomatik gönderim, tekrar gönder sayacı.
/// Başarıda token kaydedilir; router müşteriyi O5'e, esnafı E1'e götürür.
class O4VerifyEmailScreen extends ConsumerStatefulWidget {
  const O4VerifyEmailScreen({super.key, required this.email, this.resendIn});
  final String email;
  final int? resendIn;

  @override
  ConsumerState<O4VerifyEmailScreen> createState() => _O4VerifyEmailScreenState();
}

class _O4VerifyEmailScreenState extends ConsumerState<O4VerifyEmailScreen> {
  final _code = TextEditingController();
  final _resendKey = GlobalKey<ResendCodeLinkState>();
  bool _loading = false;
  String? _error;

  String get _email => widget.email.isNotEmpty ? widget.email : (ref.read(sessionProvider)?.user.email ?? '');

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_loading) return;
    final code = _code.text;
    if (code.length != 6) {
      setState(() => _error = '6 haneli kodu eksiksiz gir.');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await ref.read(authControllerProvider.notifier).verifyEmail(email: _email, code: code);
      // Router yönlendirir.
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.code == ApiErrorCode.alreadyVerified) {
        AppSnack.show(e.message);
        context.go(AppRoutes.login);
        return;
      }
      setState(() => _error = e.field('code') ?? e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<int?> _resend() async {
    try {
      final r = await ref.read(authControllerProvider.notifier).resendCode(_email);
      AppSnack.show(r.message.isEmpty ? 'Yeni kod gönderildi.' : r.message);
      _code.clear();
      if (mounted) setState(() => _error = null);
      return r.resendAvailableIn;
    } on ApiException catch (e) {
      AppSnack.show(e.message);
      return e.retryAfter ?? (e.extra['resend_available_in'] as num?)?.toInt() ?? 60;
    }
  }

  void _changeEmail() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.register);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthPage(
      showBack: true,
      onBack: _changeEmail,
      topPadding: 4,
      bottom: const Column(
        children: [
          NoteBox(
            icon: Icons.mail_outline_rounded,
            text: 'Kodu göremiyorsan gereksiz (spam) klasörüne bak. Kod 10 dakika geçerli.',
          ),
          if (AppEnv.useMock) ...[
            SizedBox(height: 10),
            NoteBox(variant: NoteVariant.demo, text: 'Mock modu: kod 123456'),
          ],
        ],
      ),
      children: [
        const IllustrationIcon(Icons.mark_email_unread_outlined),
        AuthHeading(
          title: 'E-postanı doğrula',
          subtitleSpan: TextSpan(
            children: [
              TextSpan(
                text: _email,
                style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.ink),
              ),
              const TextSpan(text: ' adresine 6 haneli bir kod gönderdik.'),
            ],
          ),
        ),
        Column(
          children: [
            CodeInput.six(
              controller: _code,
              enabled: !_loading,
              hasError: _error != null,
              onChanged: (_) {
                if (_error != null) setState(() => _error = null);
              },
              onCompleted: (_) => _submit(),
            ),
            CodeErrorText(_error),
          ],
        ),
        AppButton(label: 'Doğrula', loading: _loading, onPressed: _submit),
        Column(
          children: [
            ResendCodeLink(key: _resendKey, initialSeconds: widget.resendIn ?? 60, onResend: _resend),
            LinkText('E-postayı değiştir', onTap: _changeEmail),
          ],
        ),
      ],
    );
  }
}
