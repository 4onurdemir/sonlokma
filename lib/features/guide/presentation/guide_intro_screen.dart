import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/widgets.dart';

/// İlk açılış tanıtımı: 4 kaydırmalı sayfa. Yönlendirmeyi bilmez; "Atla"/"Başla" → [onDone].
class GuideIntroScreen extends StatefulWidget {
  const GuideIntroScreen({super.key, required this.onDone});

  final VoidCallback onDone;

  @override
  State<GuideIntroScreen> createState() => _GuideIntroScreenState();
}

class _GuideIntroScreenState extends State<GuideIntroScreen> {
  static const _pages = [
    _IntroPage(
      title: 'Gün sonunda kalan lezzetler, indirimle',
      body: 'Fırın, pastane ve restoranların gün sonunda elinde kalan ürünlerini uygun fiyata alırsın.',
    ),
    _IntroPage(
      icon: Icons.map_rounded,
      badge: Icons.search_rounded,
      title: 'Yakınındaki fırsatları bul',
      body: 'Haritada ya da listede çevrendeki ilanlara bak. İçeriği, fiyatı ve teslim saatini gör.',
    ),
    _IntroPage(
      icon: Icons.credit_card_rounded,
      badge: Icons.lock_rounded,
      title: 'Uygulamadan öde',
      body: 'Ödemeni uygulamada güvenle yaparsın, ürünün senin için ayrılır.',
    ),
    _IntroPage(
      icon: Icons.qr_code_2_rounded,
      badge: Icons.storefront_rounded,
      title: 'Dükkândan QR ile al',
      body: 'Teslim aralığında dükkâna git, QR\'ını ya da kodunu göster, ürününü al.',
    ),
  ];

  static const _slide = Duration(milliseconds: 250);

  final _controller = PageController();
  int _page = 0;
  bool _done = false;

  bool get _isLast => _page == _pages.length - 1;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Çift dokunuşta [GuideIntroScreen.onDone] iki kez çağrılmasın (çağıran `pop` yapabilir).
  void _finish() {
    if (_done) return;
    _done = true;
    widget.onDone();
  }

  void _next() {
    if (_isLast) {
      _finish();
    } else {
      _controller.nextPage(duration: _slide, curve: Curves.easeOut);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      // İlk sayfada varsayılan geri davranışı; diğerlerinde önceki sayfa.
      canPop: _page == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _controller.previousPage(duration: _slide, curve: Curves.easeOut);
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: Column(
            children: [
              Align(
                alignment: Alignment.centerRight,
                child: Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.xs, right: AppSpacing.sm),
                  child: AppButton.text(label: 'Atla', expand: false, onPressed: _finish),
                ),
              ),
              Expanded(
                child: PageView(
                  controller: _controller,
                  onPageChanged: (i) => setState(() => _page = i),
                  children: _pages,
                ),
              ),
              _Dots(count: _pages.length, index: _page),
              Padding(
                padding: const EdgeInsets.fromLTRB(AppSpacing.page, AppSpacing.xl, AppSpacing.page, AppSpacing.lg),
                child: AppButton(label: _isLast ? 'Başla' : 'İleri', onPressed: _next),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Tek tanıtım sayfası. [icon] yoksa logo gösterilir (ilk sayfa).
class _IntroPage extends StatelessWidget {
  const _IntroPage({required this.title, required this.body, this.icon, this.badge});

  final String title;
  final String body;
  final IconData? icon;
  final IconData? badge;

  @override
  Widget build(BuildContext context) {
    final icon = this.icon;
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xxl, vertical: AppSpacing.lg),
        child: ConstrainedBox(
          // Sığıyorsa dikeyde ortalı; sığmıyorsa (küçük ekran, büyük yazı) kaydırılır.
          constraints: BoxConstraints(minHeight: constraints.maxHeight - 2 * AppSpacing.lg),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon == null) const GunSonuLogo(size: 168) else _IntroArt(icon: icon, badge: badge),
              const SizedBox(height: AppSpacing.xxxl),
              Text(title, style: AppTextStyles.h1, textAlign: TextAlign.center),
              const SizedBox(height: AppSpacing.md),
              Text(
                body,
                style: AppTextStyles.bodyLg.copyWith(color: AppColors.mute),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// İkonlardan kurulu illüstrasyon: büyük [IllustrationIcon] + sağ altta küçük rozet.
class _IntroArt extends StatelessWidget {
  const _IntroArt({required this.icon, this.badge});

  final IconData icon;
  final IconData? badge;

  static const _size = 168.0;
  static const _badgeSize = 60.0;

  @override
  Widget build(BuildContext context) {
    final badge = this.badge;
    return ExcludeSemantics(
      child: SizedBox(
        width: _size + _badgeSize / 3,
        height: _size + _badgeSize / 3,
        child: Stack(
          children: [
            IllustrationIcon(icon, size: _size),
            if (badge != null)
              Positioned(
                right: 0,
                bottom: 0,
                child: Container(
                  width: _badgeSize,
                  height: _badgeSize,
                  decoration: BoxDecoration(
                    color: AppColors.secondary,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.background, width: 4),
                  ),
                  child: Icon(badge, size: 28, color: AppColors.onSecondary),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Dots extends StatelessWidget {
  const _Dots({required this.count, required this.index});

  final int count;
  final int index;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Sayfa ${index + 1}/$count',
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (var i = 0; i < count; i++)
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              margin: const EdgeInsets.symmetric(horizontal: 3),
              width: i == index ? 20 : 8,
              height: 8,
              decoration: BoxDecoration(
                color: i == index ? AppColors.heading : AppColors.line2,
                borderRadius: BorderRadius.circular(AppRadius.pill),
              ),
            ),
        ],
      ),
    );
  }
}
