import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/widgets.dart';
import '../../providers/merchant_providers.dart';
import '../widgets/merchant_listing_actions.dart';
import '../widgets/merchant_widgets.dart';

/// E3.a · İlanlarım: Yayında | Geçmiş; satır menüsü Düzenle / Kopyala ve yeni ilan aç / Yayından kaldır.
class E3aIlanlarimScreen extends ConsumerStatefulWidget {
  const E3aIlanlarimScreen({super.key});

  @override
  ConsumerState<E3aIlanlarimScreen> createState() => _E3aIlanlarimScreenState();
}

class _E3aIlanlarimScreenState extends ConsumerState<E3aIlanlarimScreen> {
  int _tab = 0;
  Map<String, int> _counts = const {};

  String get _status => _tab == 0 ? 'active' : 'past';

  @override
  Widget build(BuildContext context) {
    final value = ref.watch(merchantListingsProvider(_status));
    final c = value.value?.counts;
    if (c != null && c.isNotEmpty) _counts = c;

    return Scaffold(
      appBar: AppBar(title: const Text('İlanlarım')),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CountTabs(
            index: _tab,
            onTap: (i) => setState(() => _tab = i),
            tabs: [('Yayında', _counts['active']), ('Geçmiş', _counts['past'])],
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () async {
                ref.invalidate(merchantListingsProvider(_status));
                await ref.read(merchantListingsProvider(_status).future);
              },
              child: NotificationListener<ScrollNotification>(
                onNotification: (n) =>
                    loadMoreOnScroll(n, () => ref.read(merchantListingsProvider(_status).notifier).loadMore()),
                child: AsyncView(
                  value: value,
                  onRetry: () => ref.invalidate(merchantListingsProvider(_status)),
                  loading: const Padding(padding: EdgeInsets.all(AppSpacing.page), child: SkeletonList(count: 4)),
                  data: (page) => page.items.isEmpty
                      ? EmptyState(
                          icon: Icons.storefront_outlined,
                          title: _tab == 0 ? 'Henüz ilanın yok.' : 'Geçmiş ilan yok.',
                          actions: [
                            if (_tab == 0)
                              AppButton(
                                label: 'İlan oluştur',
                                icon: Icons.add_rounded,
                                expand: false,
                                onPressed: () => context.push(AppRoutes.merchantListingNew),
                              ),
                          ],
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(AppSpacing.page, 12, AppSpacing.page, 24),
                          itemCount: page.items.length + (page.loadingMore ? 1 : 0),
                          itemBuilder: (_, i) => i >= page.items.length
                              ? const Padding(
                                  padding: EdgeInsets.all(16),
                                  child: Center(child: CircularProgressIndicator()),
                                )
                              : BoxedListItem(
                                  first: i == 0,
                                  last: i == page.items.length - 1,
                                  child: _ListingRow(listing: page.items[i]),
                                ),
                        ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

enum _Action { edit, copy, remove }

class _ListingRow extends ConsumerWidget {
  const _ListingRow({required this.listing});
  final MerchantListing listing;

  bool get _editable => const {'active', 'sold_out'}.contains(listing.listing.status.value);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = listing.listing;
    final total = listing.totalStock > 0 ? listing.totalStock : l.stock + l.soldCount;
    final subtitle = [
      Fmt.money(l.price),
      '${listing.committedQuantity}/$total satıldı',
      Fmt.timeRange(l.pickupStart, l.pickupEnd),
      ?l.branch?.name,
    ].join(' · ');

    Future<void> onAction(_Action a) async {
      switch (a) {
        case _Action.edit:
          context.push(AppRoutes.merchantListingEdit(l.id));
        case _Action.copy:
          ref.read(listingCopySourceProvider.notifier).set(listing);
          context.push(AppRoutes.merchantListingNew);
        case _Action.remove:
          await confirmAndRemoveListing(context, ref, listing);
      }
    }

    return InkWell(
      onTap: _editable ? () => onAction(_Action.edit) : null,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 4, 12),
        child: Row(
          children: [
            ListingThumb(listing: l, width: 52, height: 52),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l.title, style: AppTextStyles.small.copyWith(fontWeight: FontWeight.w700)),
                  Text(subtitle, style: AppTextStyles.caption),
                  const SizedBox(height: 4),
                  ListingStatusBadge(l.status),
                ],
              ),
            ),
            PopupMenuButton<_Action>(
              tooltip: 'Seçenekler',
              icon: const Icon(Icons.more_vert_rounded),
              color: AppColors.surface,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.card)),
              onSelected: onAction,
              itemBuilder: (_) => [
                if (_editable) _item(_Action.edit, Icons.edit_outlined, 'Düzenle'),
                _item(_Action.copy, Icons.content_copy_rounded, 'Kopyala ve yeni ilan aç'),
                if (_editable) _item(_Action.remove, Icons.visibility_off_outlined, 'Yayından kaldır', danger: true),
              ],
            ),
          ],
        ),
      ),
    );
  }

  PopupMenuItem<_Action> _item(_Action a, IconData icon, String label, {bool danger = false}) {
    final color = danger ? AppColors.err : AppColors.ink;
    return PopupMenuItem(
      value: a,
      child: Row(
        children: [
          Icon(icon, size: 20, color: danger ? AppColors.err : AppColors.primary),
          const SizedBox(width: 12),
          Text(
            label,
            style: AppTextStyles.small.copyWith(fontWeight: FontWeight.w600, color: color),
          ),
        ],
      ),
    );
  }
}
