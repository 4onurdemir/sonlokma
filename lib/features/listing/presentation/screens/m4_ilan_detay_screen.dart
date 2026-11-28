import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/config/app_info.dart';
import '../../../../core/models/domain.dart';
import '../../../../core/router/auth_redirect.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../discover/presentation/widgets/listing_card.dart' show ListingPhoto;
import '../../../orders/presentation/widgets/report_form.dart';
import '../../../orders/presentation/widgets/ui_bits.dart';
import '../../../orders/providers/orders_providers.dart';
import '../../providers/listing_providers.dart';

/// M4 İlan detayı: galeri, fiyat, bilgi satırları, alerjen, esnaf kartı, kap, adet, sorumluluk onayı → M6.
class M4IlanDetayScreen extends ConsumerWidget {
  const M4IlanDetayScreen({super.key, required this.listingId});
  final String listingId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final value = ref.watch(listingProvider(listingId));
    return Scaffold(
      body: Stack(
        children: [
          AsyncView(
            value: value,
            onRetry: () => ref.invalidate(listingProvider(listingId)),
            loading: const _M4Skeleton(),
            data: (l) =>
                const {'expired', 'removed'}.contains(l.status.value) ? const _NotAvailable() : _M4Body(listing: l),
          ),
          // Veri gelince geri okunu gövde çizer; yüklenirken ve hatada burada.
          if (value is AsyncLoading || value.hasError)
            Positioned(
              left: 12,
              top: MediaQuery.paddingOf(context).top + 8,
              child: OverlayIconButton(
                icon: Icons.arrow_back_rounded,
                tooltip: 'Geri',
                onPressed: () => context.canPop() ? context.pop() : context.go(AppRoutes.discover),
              ),
            ),
        ],
      ),
    );
  }
}

class _M4Skeleton extends StatelessWidget {
  const _M4Skeleton();

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: EdgeInsets.zero,
      children: const [
        Skeleton(height: 300, radius: 0),
        Padding(
          padding: EdgeInsets.all(AppSpacing.page),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Skeleton(width: 140, height: 22),
              SizedBox(height: 12),
              Skeleton(width: 260, height: 26),
              SizedBox(height: 12),
              Skeleton(width: 160, height: 32),
              SizedBox(height: 16),
              Skeleton(height: 150, radius: 16),
            ],
          ),
        ),
      ],
    );
  }
}

class _NotAvailable extends StatelessWidget {
  const _NotAvailable();

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: EmptyState(
        icon: Icons.block_rounded,
        title: 'Bu ilan artık yayında değil.',
        actions: [
          AppButton.outline(
            label: 'Geri dön',
            expand: false,
            onPressed: () => context.canPop() ? context.pop() : context.go(AppRoutes.discover),
          ),
        ],
      ),
    );
  }
}

class _M4Body extends ConsumerStatefulWidget {
  const _M4Body({required this.listing});
  final Listing listing;

  @override
  ConsumerState<_M4Body> createState() => _M4BodyState();
}

class _M4BodyState extends ConsumerState<_M4Body> {
  final _shakeKey = GlobalKey<ShakeState>();
  bool _container = false;
  int _qty = 1;
  bool _consent = false;
  bool _consentError = false;
  bool _descOpen = false;

  Listing get l => widget.listing;
  bool get _soldOut => l.status.value == 'sold_out' || l.stock <= 0;
  bool get _canBuy => l.isPurchasable && !_soldOut;
  double get _total => l.price * _qty - (_container && l.hasContainerDiscount ? l.containerDiscount! : 0);

  void _buy() {
    if (!_canBuy) return;
    if (!_consent) {
      setState(() => _consentError = true);
      _shakeKey.currentState?.shake();
      return;
    }
    ref
        .read(checkoutDraftProvider.notifier)
        .set(
          CheckoutDraft(
            listingId: l.id,
            quantity: _qty,
            bringsContainer: _container && l.hasContainerDiscount,
            allergenConsent: true,
          ),
        );
    context.push(AppRoutes.checkout(l.id));
  }

  void _report() {
    if (!requireLogin(context, returnTo: AppRoutes.listing(l.id))) return;
    final business = l.business?.displayName;
    showReportSheet(
      context,
      targetType: 'listing',
      targetId: l.id,
      subtitle: business == null ? l.title : '${l.title} · $business',
    );
  }

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: EdgeInsets.zero,
            children: [
              SizedBox(
                height: _soldOut ? 260 : 300,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    _Gallery(listing: l, faded: _soldOut),
                    if (_soldOut) const _SoldOutBand(),
                    Positioned(
                      left: 12,
                      top: top + 8,
                      child: OverlayIconButton(
                        icon: Icons.arrow_back_rounded,
                        tooltip: 'Geri',
                        onPressed: () => context.canPop() ? context.pop() : context.go(AppRoutes.discover),
                      ),
                    ),
                    Positioned(
                      right: 12,
                      top: top + 8,
                      child: PopupMenuButton<String>(
                        tooltip: 'Diğer',
                        onSelected: (_) => _report(),
                        itemBuilder: (_) => [
                          PopupMenuItem(
                            value: 'report',
                            child: Row(
                              children: [
                                Icon(Icons.flag_outlined, size: 20, color: AppColors.heading),
                                const SizedBox(width: 10),
                                const Text('İlanı raporla'),
                              ],
                            ),
                          ),
                        ],
                        child: IgnorePointer(
                          child: OverlayIconButton(icon: Icons.more_vert_rounded, tooltip: 'Diğer', onPressed: () {}),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(AppSpacing.page, 14, AppSpacing.page, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _TitlePriceBlock(listing: l, soldOut: _soldOut),
                    const SizedBox(height: 12),
                    if (!_soldOut) _InfoCard(listing: l),
                    if (l.description != null && l.description!.trim().isNotEmpty && !l.isSurprise) ...[
                      const SizedBox(height: 12),
                      _Description(
                        text: l.description!,
                        open: _descOpen,
                        onOpen: () => setState(() => _descOpen = true),
                      ),
                    ],
                    if (l.isSurprise) ...[const SizedBox(height: 12), _SurpriseNote(listing: l)],
                    if (_soldOut)
                      _SoldOutBlock(business: l.business)
                    else ...[
                      const SizedBox(height: 12),
                      _AllergenCard(listing: l),
                      if (l.business != null) ...[const SizedBox(height: 12), _BusinessCard(listing: l)],
                      if (l.hasContainerDiscount && _canBuy) ...[
                        const SizedBox(height: 12),
                        _ContainerCard(listing: l, value: _container, onChanged: (v) => setState(() => _container = v)),
                      ],
                      if (_canBuy && l.stock > 1) ...[
                        const SizedBox(height: 12),
                        _QuantityRow(
                          value: _qty,
                          max: l.stock.clamp(1, 50),
                          onChanged: (v) => setState(() => _qty = v),
                        ),
                      ],
                      if (_canBuy) ...[
                        const SizedBox(height: 14),
                        _ConsentBlock(
                          shakeKey: _shakeKey,
                          value: _consent,
                          error: _consentError,
                          onChanged: (v) => setState(() {
                            _consent = v;
                            if (v) _consentError = false;
                          }),
                        ),
                      ],
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
        BottomBar(
          child: Row(
            children: [
              Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Toplam', style: AppTextStyles.caption.copyWith(fontWeight: FontWeight.w700)),
                  Text(
                    _canBuy ? Fmt.money(_total) : '—',
                    style: AppTextStyles.priceNew.copyWith(
                      fontSize: 22,
                      color: _canBuy ? AppColors.heading : AppColors.mute,
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 12),
              Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: _canBuy && !_consent ? _buy : null,
                  child: AppButton(
                    key: const Key('m4-buy'),
                    label: 'Satın al',
                    icon: null,
                    onPressed: _canBuy && _consent ? _buy : null,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Tip/kategori rozetleri, başlık, fiyat, indirim + tasarruf.
class _TitlePriceBlock extends StatelessWidget {
  const _TitlePriceBlock({required this.listing, required this.soldOut});
  final Listing listing;
  final bool soldOut;

  @override
  Widget build(BuildContext context) {
    final l = listing;
    final saving = l.oldPrice == null ? null : (l.oldPrice! - l.price);
    final percent =
        l.discountPercent ??
        (l.oldPrice != null && l.oldPrice! > 0 ? ((l.oldPrice! - l.price) / l.oldPrice! * 100).round() : null);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            AppBadge(l.type.label, variant: l.isSurprise ? BadgeVariant.secondary : BadgeVariant.accent),
            if (l.category != null) AppBadge(l.category!.name, variant: BadgeVariant.mute),
          ],
        ),
        const SizedBox(height: 12),
        Text(l.title, style: AppTextStyles.h2),
        const SizedBox(height: 12),
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.end,
          spacing: 10,
          children: [
            Text(
              Fmt.money(l.price),
              style: AppTextStyles.priceNew.copyWith(
                fontSize: soldOut ? 28 : 32,
                color: soldOut ? AppColors.mute : null,
              ),
            ),
            if (l.oldPrice != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 5),
                child: Text(Fmt.money(l.oldPrice!), style: AppTextStyles.priceOld.copyWith(fontSize: 15)),
              ),
          ],
        ),
        if (!soldOut && saving != null && saving > 0) ...[
          const SizedBox(height: 4),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (percent != null) ...[
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                  decoration: BoxDecoration(
                    color: AppColors.secondary,
                    borderRadius: BorderRadius.circular(AppRadius.xs),
                  ),
                  child: Text(
                    '%$percent indirim',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppColors.onSecondary),
                  ),
                ),
              ],
              Text(
                '${Fmt.money(saving)} tasarruf',
                style: AppTextStyles.small.copyWith(fontWeight: FontWeight.w800, color: AppColors.ok),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

/// Teslim / stok / son tüketim / uzaklık satırları.
class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.listing});
  final Listing listing;

  @override
  Widget build(BuildContext context) {
    final l = listing;
    final branch = l.branch;
    final dateFmt = DateFormat('dd.MM.yyyy');
    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      child: Column(
        children: [
          _InfoRow(icon: Icons.schedule_rounded, label: 'Teslim', value: Fmt.pickupWindow(l.pickupStart, l.pickupEnd)),
          if (l.stock > 0)
            _InfoRow(icon: Icons.inventory_2_outlined, label: 'Stok', value: '${l.stock} adet kaldı', divider: true),
          if (l.expiresOn != null)
            _InfoRow(
              icon: Icons.event_rounded,
              label: 'Son tüketim',
              value: dateFmt.format(l.expiresOn!),
              divider: true,
            ),
          if (branch != null)
            _InfoRow(
              icon: Icons.near_me_rounded,
              label: l.distanceM == null ? 'Adres' : Fmt.distance(l.distanceM),
              value: branch.address,
              divider: true,
            ),
        ],
      ),
    );
  }
}

/// Sürpriz paket içerik notu.
class _SurpriseNote extends StatelessWidget {
  const _SurpriseNote({required this.listing});
  final Listing listing;

  @override
  Widget build(BuildContext context) {
    final d = listing.description?.trim();
    return NoteBox(
      icon: Icons.redeem_rounded,
      text: ['Paketin içeriği gün sonunda kalan ürünlere göre değişir.', if (d != null && d.isNotEmpty) d].join(' '),
    );
  }
}

/// Tükendi notu + Esnafa git.
class _SoldOutBlock extends StatelessWidget {
  const _SoldOutBlock({required this.business});
  final Business? business;

  @override
  Widget build(BuildContext context) {
    final b = business;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 12),
        const NoteBox(
          variant: NoteVariant.error,
          icon: Icons.block_rounded,
          title: 'Bu ilan tükendi.',
          text: 'Esnafın diğer ilanlarına bak.',
        ),
        if (b != null) ...[
          const SizedBox(height: 12),
          AppButton.outline(
            label: 'Esnafa git',
            icon: Icons.storefront_outlined,
            onPressed: () => context.push(AppRoutes.business(b.id)),
          ),
        ],
        const SizedBox(height: 8),
      ],
    );
  }
}

/// Alerjen akordeonu (varsayılan açık) + sorumluluk metni.
class _AllergenCard extends StatelessWidget {
  const _AllergenCard({required this.listing});
  final Listing listing;

  @override
  Widget build(BuildContext context) {
    final l = listing;
    return AccordionCard(
      icon: Icons.warning_amber_rounded,
      title: 'Alerjenler',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (l.allergens.isEmpty)
            Text('Esnaf alerjen bilgisi girmedi.', style: AppTextStyles.small)
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [for (final a in l.allergens) AppBadge(a.label, variant: BadgeVariant.warn, big: true)],
            ),
          const SizedBox(height: 8),
          Text(
            'Alerjen ve içerik bilgisini esnaf verir. ${AppInfo.name} bu bilginin doğruluğunu garanti etmez. '
            'Alerjin varsa teslim alırken esnafa sor.',
            style: AppTextStyles.caption,
          ),
        ],
      ),
    );
  }
}

/// "Kabımı getireceğim" anahtarı.
class _ContainerCard extends StatelessWidget {
  const _ContainerCard({required this.listing, required this.value, required this.onChanged});
  final Listing listing;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final l = listing;
    return AppCard(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      onTap: () => onChanged(!value),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.recycling_rounded, color: AppColors.ok),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Kabımı getireceğim (−${Fmt.money(l.containerDiscount!)})',
                  style: AppTextStyles.small.copyWith(fontWeight: FontWeight.w800),
                ),
              ),
              AppToggle(key: const Key('m4-container'), value: value, onChanged: onChanged),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Kendi kabınla gelirsen esnaf ${Fmt.money(l.containerDiscount!)} indirim yapar, bir plastik kap kurtarırsın.',
            style: AppTextStyles.caption,
          ),
        ],
      ),
    );
  }
}

/// Adet seçici satırı.
class _QuantityRow extends StatelessWidget {
  const _QuantityRow({required this.value, required this.max, required this.onChanged});
  final int value;
  final int max;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text('Adet', style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w700)),
        ),
        QuantityStepper(value: value, min: 1, max: max, onChanged: onChanged),
      ],
    );
  }
}

/// Zorunlu sorumluluk onayı (onaysız Satın al'da sarsılır).
class _ConsentBlock extends StatelessWidget {
  const _ConsentBlock({required this.shakeKey, required this.value, required this.error, required this.onChanged});
  final GlobalKey<ShakeState> shakeKey;
  final bool value;
  final bool error;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Shake(
          key: shakeKey,
          child: CheckRow(
            key: const Key('m4-consent'),
            value: value,
            error: error,
            text: 'Alerjen ve içerik bilgisini okudum; bu konudaki sorumluluğun bende olduğunu kabul ediyorum.',
            onChanged: onChanged,
          ),
        ),
        if (error && !value) ...[
          const SizedBox(height: 6),
          Padding(
            padding: const EdgeInsets.only(left: 34),
            child: Text(
              'Devam etmek için onay kutusunu işaretle.',
              style: AppTextStyles.caption.copyWith(color: AppColors.err, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ],
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.icon, required this.label, required this.value, this.divider = false});
  final IconData icon;
  final String label;
  final String value;
  final bool divider;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: divider
          ? BoxDecoration(
              border: Border(top: BorderSide(color: AppColors.line)),
            )
          : null,
      child: Row(
        children: [
          Icon(icon, color: AppColors.heading, size: 22),
          const SizedBox(width: 10),
          Text(label, style: AppTextStyles.small),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.small.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

class _Description extends StatelessWidget {
  const _Description({required this.text, required this.open, required this.onOpen});
  final String text;
  final bool open;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(fontSize: 13, height: 1.45, color: AppColors.noteInk);
    return LayoutBuilder(
      builder: (context, c) {
        final tp = TextPainter(
          text: TextSpan(text: text, style: style),
          maxLines: 4,
          textDirection: Directionality.of(context),
        )..layout(maxWidth: c.maxWidth);
        final long = tp.didExceedMaxLines;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(text, style: style, maxLines: open ? null : 4, overflow: open ? null : TextOverflow.ellipsis),
            if (long && !open)
              GestureDetector(
                onTap: onOpen,
                child: Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text('Devamını oku', style: AppTextStyles.link),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _BusinessCard extends StatelessWidget {
  const _BusinessCard({required this.listing});
  final Listing listing;

  @override
  Widget build(BuildContext context) {
    final b = listing.business!;
    final r = b.rating;
    final parts = [
      if (r != null && r.count > 0) '${r.count} değerlendirme' else 'Henüz değerlendirme yok',
      if (listing.branch != null) listing.branch!.name,
    ];
    return AppCard(
      padding: const EdgeInsets.all(12),
      onTap: () => context.push(AppRoutes.business(b.id)),
      child: Row(
        children: [
          BusinessLogo(name: b.displayName, url: b.logoUrl),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(b.displayName, style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w800)),
                Text.rich(
                  TextSpan(
                    children: [
                      if (r != null && r.count > 0)
                        TextSpan(
                          text: '★ ${Fmt.rating(r.average)} · ',
                          style: TextStyle(color: AppColors.secondary, fontWeight: FontWeight.w800),
                        ),
                      TextSpan(text: parts.join(' · ')),
                    ],
                  ),
                  style: AppTextStyles.caption,
                ),
              ],
            ),
          ),
          Icon(Icons.chevron_right_rounded, color: AppColors.chevron),
        ],
      ),
    );
  }
}

class _SoldOutBand extends StatelessWidget {
  const _SoldOutBand();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Transform.rotate(
        angle: -0.105,
        child: Container(
          width: double.infinity,
          color: AppColors.primary,
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Text(
            'TÜKENDİ',
            textAlign: TextAlign.center,
            style: AppTextStyles.h2.copyWith(color: AppColors.onPrimary, fontSize: 26, letterSpacing: 1.5),
          ),
        ),
      ),
    );
  }
}

class _Gallery extends StatefulWidget {
  const _Gallery({required this.listing, this.faded = false});
  final Listing listing;
  final bool faded;

  @override
  State<_Gallery> createState() => _GalleryState();
}

class _GalleryState extends State<_Gallery> {
  int _index = 0;

  List<String> get _photos => widget.listing.photos.where((p) => p.trim().isNotEmpty).toList();

  @override
  Widget build(BuildContext context) {
    final photos = _photos;
    final placeholder = _GalleryPlaceholder(listing: widget.listing, faded: widget.faded);
    if (photos.isEmpty) return placeholder;
    return Stack(
      fit: StackFit.expand,
      children: [
        PageView.builder(
          itemCount: photos.length,
          onPageChanged: (i) => setState(() => _index = i),
          itemBuilder: (_, i) => GestureDetector(
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                fullscreenDialog: true,
                builder: (_) => _PhotoViewer(photos: photos, initial: i),
              ),
            ),
            child: CachedNetworkImage(
              imageUrl: photos[i],
              memCacheWidth: (MediaQuery.sizeOf(context).width * MediaQuery.devicePixelRatioOf(context)).round(),
              fit: BoxFit.cover,
              placeholder: (_, _) => placeholder,
              errorWidget: (_, _, _) => placeholder,
            ),
          ),
        ),
        if (photos.length > 1) ...[
          Positioned(
            bottom: 12,
            left: 0,
            right: 0,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < photos.length; i++)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    width: i == _index ? 18 : 6,
                    height: 6,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(3),
                      color: Colors.white.withValues(alpha: i == _index ? 1 : .6),
                    ),
                  ),
              ],
            ),
          ),
          Positioned(
            right: 12,
            bottom: 10,
            child: AppBadge('${_index + 1}/${photos.length}', variant: BadgeVariant.light),
          ),
        ],
      ],
    );
  }
}

/// Fotoğrafsız / yüklenemeyen galeri zemini.
class _GalleryPlaceholder extends StatelessWidget {
  const _GalleryPlaceholder({required this.listing, required this.faded});
  final Listing listing;
  final bool faded;

  @override
  Widget build(BuildContext context) => Opacity(
    opacity: faded ? .6 : 1,
    child: ListingPhoto(listing: listing, emojiSize: 120),
  );
}

class _PhotoViewer extends StatelessWidget {
  const _PhotoViewer({required this.photos, required this.initial});
  final List<String> photos;
  final int initial;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.close_rounded),
          tooltip: 'Kapat',
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: PageView.builder(
        controller: PageController(initialPage: initial),
        itemCount: photos.length,
        itemBuilder: (_, i) => InteractiveViewer(
          maxScale: 4,
          child: Center(
            child: CachedNetworkImage(
              imageUrl: photos[i],
              memCacheWidth: (MediaQuery.sizeOf(context).width * MediaQuery.devicePixelRatioOf(context)).round(),
              fit: BoxFit.contain,
              errorWidget: (_, _, _) => const Icon(Icons.broken_image_outlined, color: Colors.white54, size: 48),
            ),
          ),
        ),
      ),
    );
  }
}
