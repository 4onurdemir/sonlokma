import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

class AppNavItem {
  const AppNavItem({required this.icon, required this.activeIcon, required this.label, this.badge, this.key});
  final IconData icon;
  final IconData activeIcon;
  final String label;

  /// Kırmızı sayı rozeti (ör. aktif sipariş sayısı). `null`/0 → yok.
  final int? badge;

  /// Öğenin anahtarı (rehber ipucu hedefi: `GuideKeys`).
  final Key? key;
}

/// Alt menü (.bn): seçili sekmede açık latte hap; [featuredIndex] verilirse o öğe öne çıkan
/// yuvarlak buton olur (esnaf "Teslim et").
class AppBottomNav extends StatelessWidget {
  const AppBottomNav({
    super.key,
    required this.items,
    required this.currentIndex,
    required this.onTap,
    this.featuredIndex,
  });

  final List<AppNavItem> items;
  final int currentIndex;
  final ValueChanged<int> onTap;
  final int? featuredIndex;

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.line)),
      ),
      padding: EdgeInsets.only(left: 4, right: 4, bottom: bottom),
      height: 66 + bottom,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < items.length; i++)
            Expanded(
              child: i == featuredIndex
                  ? _FeaturedItem(key: items[i].key, item: items[i], selected: i == currentIndex, onTap: () => onTap(i))
                  : _NavItem(key: items[i].key, item: items[i], selected: i == currentIndex, onTap: () => onTap(i)),
            ),
        ],
      ),
    );
  }
}

const _labelStyle = TextStyle(fontFamily: AppFonts.text, fontSize: 11.5, fontWeight: FontWeight.w700);

class _NavItem extends StatelessWidget {
  const _NavItem({super.key, required this.item, required this.selected, required this.onTap});
  final AppNavItem item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.heading : AppColors.mute;
    return Semantics(
      selected: selected,
      button: true,
      label: item.label,
      child: InkResponse(
        onTap: onTap,
        radius: 36,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  width: 58,
                  height: 30,
                  decoration: BoxDecoration(
                    color: selected ? AppColors.accentSoft : Colors.transparent,
                    borderRadius: BorderRadius.circular(15),
                  ),
                  alignment: Alignment.center,
                  child: Icon(selected ? item.activeIcon : item.icon, size: 23, color: color),
                ),
                if ((item.badge ?? 0) > 0) Positioned(top: -2, right: 6, child: _Dot(count: item.badge!)),
              ],
            ),
            const SizedBox(height: 3),
            Text(
              item.label,
              style: _labelStyle.copyWith(color: color),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}

class _FeaturedItem extends StatelessWidget {
  const _FeaturedItem({super.key, required this.item, required this.selected, required this.onTap});
  final AppNavItem item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: selected,
      button: true,
      label: item.label,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.topCenter,
          children: [
            // Menü çubuğunun üstüne taşan yuvarlak buton (tasarım: margin-top -26).
            Positioned(
              top: -22,
              child: Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  color: selected ? AppColors.heading : AppColors.accent,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.surface, width: 4),
                  boxShadow: const [
                    BoxShadow(color: Color(0x804A2419), blurRadius: 14, offset: Offset(0, 6), spreadRadius: -4),
                  ],
                ),
                alignment: Alignment.center,
                child: Icon(item.activeIcon, size: 27, color: selected ? AppColors.onHeading : AppColors.onAccent),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 8,
              child: Text(
                item.label,
                textAlign: TextAlign.center,
                style: _labelStyle.copyWith(color: selected ? AppColors.heading : AppColors.mute),
                maxLines: 1,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot({required this.count});
  final int count;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minWidth: 17),
      height: 17,
      padding: const EdgeInsets.symmetric(horizontal: 4),
      decoration: BoxDecoration(
        color: AppColors.err,
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: AppColors.surface, width: 2),
      ),
      alignment: Alignment.center,
      child: Text(
        count > 99 ? '99+' : '$count',
        style: TextStyle(color: AppColors.onErr, fontSize: 10, fontWeight: FontWeight.w800, height: 1),
      ),
    );
  }
}
