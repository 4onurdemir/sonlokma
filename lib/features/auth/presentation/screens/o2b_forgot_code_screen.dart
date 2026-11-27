import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/api/api_exception.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/widgets.dart';
import '../../providers/auth_providers.dart';
import '../widgets/auth_page.dart';
import '../widgets/code_error_text.dart';
import '../widgets/resend_code_link.dart';

/// O2.b Şifremi unuttum · kod. Kod harcanmadan sınanır (`verify-reset-code`), sonra O2.c.
class O2bForgotCodeScreen extends ConsumerStatefulWidget {
  const O2bForgotCodeScreen({super.key, required this.email});
  final String email;

  @override
  ConsumerState<O2bForgotCodeScreen> createState() => _O2bForgotCodeScreenState();
}

class _O2bForgotCodeScreenState extends ConsumerState<O2bForgotCodeScreen> {
  final _code = TextEditingController();
  final _resendKey = GlobalKey<ResendCodeLinkState>();
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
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
      await ref.read(authControllerProvider.notifier).verifyResetCode(widget.email, code);
      if (!mounted) return;
      context.push(AppRoutes.forgotResetFor(widget.email, code));
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.field('code') ?? e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<int?> _resend() async {
    try {
      final r = await ref.read(authControllerProvider.notifier).resendCode(widget.email, purpose: CodePurpose.reset);
      AppSnack.show(r.message.isEmpty ? 'Yeni kod gönderildi.' : r.message);
      _code.clear();
      setState(() => _error = null);
      return r.resendAvailableIn;
    } on ApiException catch (e) {
      AppSnack.show(e.message);
      return e.retryAfter ?? 60;
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthPage(
      showBack: true,
      children: [
        AuthHeading(
          title: 'Kodu gir',
          subtitleSpan: TextSpan(
            children: [
              TextSpan(
                text: widget.email,
                style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.ink),
              ),
              const TextSpan(text: ' adresine gönderdiğimiz 6 haneli kodu yaz.'),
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
        ResendCodeLink(key: _resendKey, onResend: _resend),
        ListenableBuilder(
          listenable: _code,
          builder: (_, _) =>
              AppButton(label: 'Devam', loading: _loading, onPressed: _code.text.length == 6 ? _submit : null),
        ),
      ],
    );
  }
}
