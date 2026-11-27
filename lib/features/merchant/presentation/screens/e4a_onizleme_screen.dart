import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/api/api_exception.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/widgets.dart';
import '../../providers/merchant_providers.dart';
import '../widgets/merchant_listing_actions.dart';
import '../widgets/merchant_widgets.dart';

/// E4.a · Önizleme: M4'ün müşteri görünümü (salt okunur). `POST /merchant/listings/preview`; fotoğraflar yerelden.
class E4aOnizlemeScreen extends ConsumerStatefulWidget {
  const E4aOnizlemeScreen({super.key});

  @override
  ConsumerState<E4aOnizlemeScreen> createState() => _E4aOnizlemeScreenState();
}

class _E4aOnizlemeScreenState extends ConsumerState<E4aOnizlemeScreen> {
  late final ListingDraft? _draft = ref.read(listingPreviewDraftProvider);
  late Future<ListingPreview>? _future = _load();
  bool _publishing = false;

  Future<ListingPreview>? _load() {
    final d = _draft;
    if (d == null) return null;
    return ref.read(merchantRepositoryProvider).previewListing(d);
  }

  void _back() => context.canPop() ? context.pop() : context.go(AppRoutes.merchantHome);

  Future<void> _publish() async {
    final d = _draft;
    if (d == null) return;
    if (d.photoCount == 0) {
      AppSnack.show('En az bir fotoğraf ekle.');
      return _back();
    }
    setState(() => _publishing = true);
    try {
      await saveListing(ref, d);
      if (mounted) context.go(AppRoutes.merchantHome);
    } on ApiException catch (e) {
      AppSnack.show(e.message);
      if (mounted) setState(() => _publishing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = _draft;
    return Scaffold(
      appBar: AppBar(title: const Text('Önizleme')),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: AppColors.surface,
          border: Border(top: BorderSide(color: AppColors.line)),
        ),
        padding: EdgeInsets.fromLTRB(16, 12, 16, 12 + MediaQuery.paddingOf(context).bottom),
        child: Row(
          children: [
            Expanded(
              child: AppButton.outline(label: 'Düzenlemeye dön', size: AppButtonSize.medium, onPressed: _back),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: AppButton(
                label: d?.isEdit == true ? 'Kaydet' : 'Yayınla',
                size: AppButtonSize.medium,
                loading: _publishing,
                onPressed: d == null ? null : _publish,
              ),
            ),
          ],
        ),
      ),
      body: d == null
          ? const EmptyState(icon: Icons.visibility_outlined, title: 'Önizlenecek ilan yok.')
          : FutureBuilder<ListingPreview>(
              future: _future,
              builder: (context, snap) {
                if (snap.hasError) {
                  return ErrorState(error: snap.error, onRetry: () => setState(() => _future = _load()));
                }
                if (!snap.hasData) return const Center(child: GunSonuLoader());
                return _PreviewBody(preview: snap.data!, draft: d);
              },
            ),
    );
  }
}

class _PreviewBody extends StatelessWidget {
  const _PreviewBody({required this.preview, required this.draft});
  final ListingPreview preview;
  final ListingDraft draft;

  @override
  Widget build(BuildContext context) {
    final l = preview.listing;
    final photo = [...draft.localPhotos, ...draft.remotePhotos].firstOrNull;
    Widget row(IconData icon, String label, String value, {bool first = false}) => Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        border: first ? null : const Border(top: BorderSide(color: AppColors.line)),
      ),
      child: Row(
        children: [
          Icon(icon, size: 20, color: AppColors.primary),
          const SizedBox(width: 10),
          Expanded(child: Text(label, style: AppTextStyles.small)),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: AppTextStyles.small.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );

    final rows = <Widget>[
      row(Icons.schedule_rounded, 'Teslim', Fmt.pickupWindow(l.pickupStart, l.pickupEnd), first: true),
      row(Icons.inventory_2_outlined, 'Stok', '${draft.stock} adet'),
      if (l.hasContainerDiscount) row(Icons.recycling_rounded, 'Kabını getir', '−${Fmt.money(l.containerDiscount!)}'),
      if (l.allergens.isNotEmpty)
        row(Icons.warning_amber_rounded, 'Alerjenler', l.allergens.map((a) => a.label).join(', ')),
      if (l.branch != null) row(Icons.place_outlined, 'Şube', l.branch!.name),
    ];

    return ListView(
      padding: EdgeInsets.zero,
      children: [
        Container(
          color: AppColors.secondarySoft,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              const Icon(Icons.visibility_outlined, size: 19, color: AppColors.secondary),
              const SizedBox(width: 10),
              Text('Müşteriler ilanını böyle görecek.', style: AppTextStyles.small.copyWith(color: AppColors.noteInk)),
            ],
          ),
        ),
        ListingThumb(listing: l, photo: photo, height: 200, radius: 0, iconSize: 90),
        Padding(
          padding: const EdgeInsets.fromLTRB(AppSpacing.page, 14, AppSpacing.page, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 6,
                children: [
                  AppBadge(l.type.label, variant: BadgeVariant.accent),
                  if (l.category != null) AppBadge(l.category!.name, variant: BadgeVariant.mute),
                ],
              ),
              const SizedBox(height: 12),
              Text(l.title, style: AppTextStyles.h2),
              const SizedBox(height: 12),
              PriceRow(price: l.price, oldPrice: l.oldPrice, discountPercent: l.discountPercent),
              if (preview.pricing != null) ...[
                const SizedBox(height: 6),
                Text(
                  'Her satıştan ${Fmt.percent(preview.pricing!.commissionRate)} komisyon kesilir. '
                  'Bu satıştan eline ${Fmt.money(preview.pricing!.merchantNetPerUnit)} geçer.',
                  style: AppTextStyles.caption,
                ),
              ],
              const SizedBox(height: 12),
              AppCard(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                child: Column(children: rows),
              ),
              if ((l.description ?? '').trim().isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(l.description!, style: AppTextStyles.body),
              ],
              for (final w in preview.warnings) ...[
                const SizedBox(height: 12),
                NoteBox(variant: NoteVariant.warn, text: w),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
