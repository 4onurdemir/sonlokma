import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_theme.dart';

/// Giriş öncesi ekranların ortak iskeleti: (isteğe bağlı) geri oku, 16 yan boşluk, kaydırılabilir
/// içerik. `bottom` içerik kısa olduğunda ekranın altına yaslanır (tasarımdaki `mt-a`).
class AuthPage extends StatelessWidget {
  const AuthPage({
    super.key,
    required this.children,
    this.bottom,
    this.showBack = false,
    this.onBack,
    this.topPadding = 8,
    this.gap = AppSpacing.xl,
    this.crossAxisAlignment = CrossAxisAlignment.start,
  });

  final List<Widget> children;
  final Widget? bottom;
  final bool showBack;
  final VoidCallback? onBack;
  final double topPadding;
  final double gap;
  final CrossAxisAlignment crossAxisAlignment;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: showBack
          ? AppBar(
              leading: IconButton(
                icon: const Icon(Icons.arrow_back_rounded),
                tooltip: 'Geri',
                onPressed: onBack ?? () => context.canPop() ? context.pop() : context.go(AppRoutes.login),
              ),
            )
          : null,
      body: SafeArea(
        top: !showBack,
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: EdgeInsets.fromLTRB(AppSpacing.page, topPadding, AppSpacing.page, 24),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight - topPadding - 24),
              child: IntrinsicHeight(
                child: Column(
                  crossAxisAlignment: crossAxisAlignment,
                  children: [
                    for (var i = 0; i < children.length; i++) ...[if (i > 0) SizedBox(height: gap), children[i]],
                    if (bottom != null) ...[const Spacer(), SizedBox(height: gap), bottom!],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Başlık + açıklama bloğu (`hd1` + `mu`).
class AuthHeading extends StatelessWidget {
  const AuthHeading({super.key, required this.title, this.subtitle, this.subtitleSpan, this.titleSize});

  final String title;
  final String? subtitle;
  final InlineSpan? subtitleSpan;
  final double? titleSize;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: titleSize == null ? AppTextStyles.h1 : AppTextStyles.h1.copyWith(fontSize: titleSize)),
        if (subtitle != null || subtitleSpan != null) ...[
          const SizedBox(height: 8),
          Text.rich(subtitleSpan ?? TextSpan(text: subtitle), style: AppTextStyles.bodyMute),
        ],
      ],
    );
  }
}

/// "Hesabın yok mu? **Kayıt ol**" satırı.
class AuthSwitchLink extends StatelessWidget {
  const AuthSwitchLink({super.key, required this.text, required this.action, required this.onTap});
  final String text;
  final String action;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          child: Text.rich(
            TextSpan(
              children: [
                TextSpan(text: '$text '),
                TextSpan(text: action, style: AppTextStyles.link),
              ],
            ),
            style: AppTextStyles.small.copyWith(color: AppColors.mute),
          ),
        ),
      ),
    );
  }
}

/// Bağlantı görünümlü metin butonu (.lnk).
class LinkText extends StatelessWidget {
  const LinkText(this.text, {super.key, required this.onTap, this.align = Alignment.center});
  final String text;
  final VoidCallback? onTap;
  final Alignment align;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: align,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
          child: Text(text, style: AppTextStyles.link.copyWith(color: onTap == null ? AppColors.mute : null)),
        ),
      ),
    );
  }
}
