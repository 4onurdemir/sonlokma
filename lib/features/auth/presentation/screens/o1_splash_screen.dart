import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/widgets.dart';
import '../../providers/auth_providers.dart';

/// O1 Açılış: token varsa `me` ile oturumu kurar; yönlendirmeyi router yapar (core/router/auth_redirect.dart).
class O1SplashScreen extends ConsumerStatefulWidget {
  const O1SplashScreen({super.key});

  @override
  ConsumerState<O1SplashScreen> createState() => _O1SplashScreenState();
}

class _O1SplashScreenState extends ConsumerState<O1SplashScreen> {
  bool _busy = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _boot());
  }

  Future<void> _boot() async {
    setState(() => _busy = true);
    // Marka bir an görünsün.
    await Future.wait([
      ref.read(authControllerProvider.notifier).bootstrap(),
      Future<void>.delayed(const Duration(milliseconds: 900)),
    ]);
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final error = ref.watch(authControllerProvider.select((s) => s.bootError));
    final showError = error != null && !_busy;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 40),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const AppLogo(size: 108),
                      const SizedBox(height: 16),
                      const Text('Gün Sonu', style: AppTextStyles.display),
                      const SizedBox(height: 16),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 230),
                        child: Text(
                          'Gün sonu yemekleri, yakınındaki esnaftan yarı fiyatına.',
                          style: AppTextStyles.bodyLg.copyWith(color: AppColors.mute),
                          textAlign: TextAlign.center,
                        ),
                      ),
                      const SizedBox(height: 44),
                      if (showError) ...[
                        Text(
                          error.isNetwork ? 'İnternet bağlantısı yok' : error.message,
                          style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w700),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 12),
                        AppButton(
                          label: 'Tekrar dene',
                          icon: Icons.refresh_rounded,
                          expand: false,
                          size: AppButtonSize.medium,
                          onPressed: _boot,
                        ),
                      ] else
                        const SizedBox(
                          width: 30,
                          height: 30,
                          child: CircularProgressIndicator(strokeWidth: 3.5, strokeCap: StrokeCap.round),
                        ),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(bottom: 24),
              child: Text(
                'SKH 2 AÇLIĞA SON · SKH 12 SORUMLU TÜKETİM',
                style: AppTextStyles.tiny.copyWith(fontWeight: FontWeight.w700, letterSpacing: 0.44),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
