import 'dart:math' as math;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';

/// İlan / sipariş ekranlarında ortak küçük parçalar (tasarım sınıfları: .kv, .ckr/.cb, .tg, .stp, .acc, .bbar, .ib.bgw, .logo).

/// `.kv` satırı; [total] → `.kv.tot`.
class KvRow extends StatelessWidget {
  const KvRow(this.label, this.value, {super.key, this.total = false, this.valueColor, this.valueWidget});
  final String label;
  final String value;
  final bool total;
  final Color? valueColor;
  final Widget? valueWidget;

  @override
  Widget build(BuildContext context) {
    final row = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: total
              ? AppTextStyles.body.copyWith(fontSize: 16, fontWeight: FontWeight.w700)
              : AppTextStyles.body.copyWith(fontSize: 13.5, color: AppColors.mute),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Align(
            alignment: Alignment.centerRight,
            child:
                valueWidget ??
                Text(
                  value,
                  textAlign: TextAlign.right,
                  style: total
                      ? AppTextStyles.priceNew.copyWith(fontSize: 20)
                      : AppTextStyles.body.copyWith(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: valueColor ?? AppColors.ink,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                ),
          ),
        ),
      ],
    );
    if (!total) return Padding(padding: const EdgeInsets.symmetric(vertical: 3), child: row);
    return Container(
      margin: const EdgeInsets.only(top: 6),
      padding: const EdgeInsets.only(top: 10),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: AppColors.line2)),
      ),
      child: row,
    );
  }
}

/// `.ckr` onay kutusu satırı. [locked] → gri kilitli işaret (`.cb.lk`).
class CheckRow extends StatelessWidget {
  const CheckRow({
    super.key,
    required this.value,
    required this.text,
    this.onChanged,
    this.locked = false,
    this.error = false,
    this.textStyle,
  });
  final bool value;
  final String text;
  final ValueChanged<bool>? onChanged;
  final bool locked;
  final bool error;
  final TextStyle? textStyle;

  @override
  Widget build(BuildContext context) {
    final on = value || locked;
    final bg = locked ? AppColors.disabledFg : (on ? AppColors.control : AppColors.surface);
    final border = error && !on
        ? AppColors.err
        : (locked ? AppColors.disabledFg : (on ? AppColors.control : AppColors.checkboxBorder));
    return Semantics(
      checked: on,
      child: InkWell(
        onTap: onChanged == null ? null : () => onChanged!(!value),
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 120),
                width: 22,
                height: 22,
                margin: const EdgeInsets.only(top: 1),
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: border, width: 2),
                ),
                child: on ? Icon(Icons.check_rounded, size: 17, color: AppColors.onControl) : null,
              ),
              const SizedBox(width: 12),
              Expanded(child: Text(text, style: textStyle ?? AppTextStyles.small)),
            ],
          ),
        ),
      ),
    );
  }
}

/// `.tg` anahtarı.
class AppToggle extends StatelessWidget {
  const AppToggle({super.key, required this.value, required this.onChanged});
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      toggled: value,
      child: GestureDetector(
        onTap: () => onChanged(!value),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          width: 52,
          height: 32,
          decoration: BoxDecoration(
            color: value ? AppColors.control : AppColors.switchTrackOff,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: value ? AppColors.control : AppColors.placeholder, width: 2),
          ),
          child: AnimatedAlign(
            duration: const Duration(milliseconds: 150),
            alignment: value ? Alignment.centerRight : Alignment.centerLeft,
            child: Container(
              margin: EdgeInsets.symmetric(horizontal: value ? 2 : 6),
              width: value ? 24 : 16,
              height: value ? 24 : 16,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: value ? AppColors.onControl : AppColors.switchThumbOff,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// `.stp` adet seçici.
class QuantityStepper extends StatelessWidget {
  const QuantityStepper({
    super.key,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
  });
  final int value;
  final int min;
  final int max;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 44,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.line2, width: 1.5),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _StepButton(
            icon: Icons.remove_rounded,
            tooltip: 'Azalt',
            onTap: value > min ? () => onChanged(value - 1) : null,
          ),
          SizedBox(
            width: 36,
            child: Text('$value', textAlign: TextAlign.center, style: AppTextStyles.h3.copyWith(fontSize: 18)),
          ),
          _StepButton(
            icon: Icons.add_rounded,
            tooltip: 'Artır',
            onTap: value < max ? () => onChanged(value + 1) : null,
          ),
        ],
      ),
    );
  }
}

class _StepButton extends StatelessWidget {
  const _StepButton({required this.icon, required this.tooltip, required this.onTap});
  final IconData icon;
  final String tooltip;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 44,
    height: 44,
    child: IconButton(
      tooltip: tooltip,
      onPressed: onTap,
      icon: Icon(icon, size: 22),
      color: AppColors.heading,
      disabledColor: AppColors.disabledFg,
    ),
  );
}

/// `.card` içinde `.acc` akordeon (varsayılan açık).
class AccordionCard extends StatefulWidget {
  const AccordionCard({
    super.key,
    required this.icon,
    required this.title,
    required this.child,
    this.initiallyOpen = true,
    this.iconColor,
  });
  final IconData icon;
  final String title;
  final Widget child;
  final bool initiallyOpen;
  final Color? iconColor; // varsayılan: heading

  @override
  State<AccordionCard> createState() => _AccordionCardState();
}

class _AccordionCardState extends State<AccordionCard> {
  late bool _open = widget.initiallyOpen;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.line),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: () => setState(() => _open = !_open),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Icon(widget.icon, color: widget.iconColor ?? AppColors.heading, size: 22),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(widget.title, style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w700)),
                  ),
                  Icon(_open ? Icons.expand_less_rounded : Icons.expand_more_rounded, color: AppColors.mute),
                ],
              ),
            ),
          ),
          if (_open) Padding(padding: const EdgeInsets.fromLTRB(14, 0, 14, 14), child: widget.child),
        ],
      ),
    );
  }
}

/// `.bbar` sabit alt çubuk.
class BottomBar extends StatelessWidget {
  const BottomBar({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.line)),
      ),
      padding: EdgeInsets.fromLTRB(16, 12, 16, 12 + MediaQuery.paddingOf(context).bottom),
      child: child,
    );
  }
}

/// `.ib.bgw` fotoğraf üstü yuvarlak buton.
class OverlayIconButton extends StatelessWidget {
  const OverlayIconButton({super.key, required this.icon, required this.onPressed, required this.tooltip});
  final IconData icon;
  final VoidCallback onPressed;
  final String tooltip;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface.withValues(alpha: .94),
      shape: const CircleBorder(),
      elevation: 1.5,
      shadowColor: AppColors.scrim,
      child: IconButton(
        tooltip: tooltip,
        onPressed: onPressed,
        icon: Icon(icon, color: AppColors.ink),
        constraints: const BoxConstraints.tightFor(width: 40, height: 40),
        padding: EdgeInsets.zero,
      ),
    );
  }
}

/// `.logo` daire: logo görseli ya da baş harfler.
class BusinessLogo extends StatelessWidget {
  const BusinessLogo({super.key, required this.name, this.url, this.size = 44, this.borderColor});
  final String name;
  final String? url;
  final double size;
  final Color? borderColor;

  static String initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    final s = parts.take(2).map((p) => p.characters.first).join();
    return s.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final fallback = Center(
      child: Text(
        initials(name),
        style: AppTextStyles.h3.copyWith(fontSize: size * .34, color: AppColors.heading, fontWeight: FontWeight.w800),
      ),
    );
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.avatarBg,
        border: Border.all(color: borderColor ?? AppColors.line, width: borderColor == null ? 1 : 4),
      ),
      clipBehavior: Clip.antiAlias,
      child: (url == null || url!.isEmpty)
          ? fallback
          : CachedNetworkImage(
              imageUrl: url!,
              memCacheWidth: (size * MediaQuery.devicePixelRatioOf(context)).round(),
              fit: BoxFit.cover,
              placeholder: (_, _) => fallback,
              errorWidget: (_, _, _) => fallback,
            ),
    );
  }
}

/// Yatay sarsıntı (onaysız Satın al).
class Shake extends StatefulWidget {
  const Shake({super.key, required this.child});
  final Widget child;

  @override
  State<Shake> createState() => ShakeState();
}

class ShakeState extends State<Shake> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 420));

  void shake() => _c.forward(from: 0);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (_, child) =>
          Transform.translate(offset: Offset(math.sin(_c.value * math.pi * 6) * 8 * (1 - _c.value), 0), child: child),
      child: widget.child,
    );
  }
}

/// Yıldız satırı (`★ 4,8`).
class StarText extends StatelessWidget {
  const StarText(this.text, {super.key, this.size = 13});
  final String text;
  final double size;

  @override
  Widget build(BuildContext context) => Text(
    '★ $text',
    style: AppTextStyles.body.copyWith(fontSize: size, fontWeight: FontWeight.w800, color: AppColors.secondary),
  );
}
