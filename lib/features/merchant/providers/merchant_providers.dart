import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/api/api_client.dart';
import '../../../core/config/env.dart';
import '../data/merchant_api_repository.dart';
import '../data/merchant_mock_repository.dart';
import '../data/merchant_repository.dart';

export '../data/merchant_repository.dart';

final merchantRepositoryProvider = Provider<MerchantRepository>(
  (ref) => AppEnv.useMock ? MockMerchantRepository() : ApiMerchantRepository(ref.read(apiClientProvider)),
);

// ---------------- Veri ----------------

/// E3 özeti.
final merchantSummaryProvider = FutureProvider.autoDispose<MerchantSummary>(
  (ref) => ref.read(merchantRepositoryProvider).summary(),
);

typedef OrdersQuery = ({String tab, String range});

/// Sayfalı liste durumu (sonsuz kaydırma; aynı anda tek istek).
class PagedList<T> {
  const PagedList({
    required this.items,
    this.counts = const {},
    this.page = 1,
    this.lastPage = 1,
    this.loadingMore = false,
  });
  final List<T> items;
  final Map<String, int> counts;
  final int page;
  final int lastPage;
  final bool loadingMore;
  bool get hasMore => page < lastPage;

  PagedList<T> append(CountedPage<T> next) => PagedList(
    items: [...items, ...next.items],
    counts: next.counts.isEmpty ? counts : next.counts,
    page: next.page.currentPage,
    lastPage: next.page.lastPage,
  );

  factory PagedList.first(CountedPage<T> p) =>
      PagedList(items: p.items, counts: p.counts, page: p.page.currentPage, lastPage: p.page.lastPage);
}

abstract class _Pager<T> extends AsyncNotifier<PagedList<T>> {
  Future<CountedPage<T>> fetch(int page);

  @override
  Future<PagedList<T>> build() async => PagedList.first(await fetch(1));

  Future<void> loadMore() async {
    final cur = state.value;
    if (cur == null || !cur.hasMore || cur.loadingMore) return;
    state = AsyncData(
      PagedList(items: cur.items, counts: cur.counts, page: cur.page, lastPage: cur.lastPage, loadingMore: true),
    );
    try {
      final next = await fetch(cur.page + 1);
      if (ref.mounted) state = AsyncData(cur.append(next));
    } catch (_) {
      if (ref.mounted) state = AsyncData(cur);
    }
  }
}

class MerchantOrdersPager extends _Pager<MerchantOrder> {
  MerchantOrdersPager(this.query);
  final OrdersQuery query;
  @override
  Future<CountedPage<MerchantOrder>> fetch(int page) =>
      ref.read(merchantRepositoryProvider).orders(tab: query.tab, range: query.range, page: page);
}

class MerchantListingsPager extends _Pager<MerchantListing> {
  MerchantListingsPager(this.status);
  final String status;
  @override
  Future<CountedPage<MerchantListing>> fetch(int page) =>
      ref.read(merchantRepositoryProvider).listings(status: status, page: page);
}

/// E6 sekme listesi (+ rozet sayıları), sayfalı.
final merchantOrdersProvider = AsyncNotifierProvider.autoDispose
    .family<MerchantOrdersPager, PagedList<MerchantOrder>, OrdersQuery>(MerchantOrdersPager.new);

/// E6.a / E5.b / E7.
final merchantOrderProvider = FutureProvider.autoDispose.family<MerchantOrder, String>(
  (ref, id) => ref.read(merchantRepositoryProvider).order(id),
);

/// E3.a sekmeleri: `active` | `past`, sayfalı.
final merchantListingsProvider = AsyncNotifierProvider.autoDispose
    .family<MerchantListingsPager, PagedList<MerchantListing>, String>(MerchantListingsPager.new);

/// E4 düzenleme formu.
final merchantListingProvider = FutureProvider.autoDispose.family<ListingResult, String>(
  (ref, id) => ref.read(merchantRepositoryProvider).listing(id),
);

/// E2 / E9 / E4 (şube listesi).
final ownBusinessProvider = FutureProvider.autoDispose<OwnBusiness>(
  (ref) => ref.read(merchantRepositoryProvider).business(),
);

/// Bekleyen sipariş sayısı (alt menü "Siparişler" rozeti).
final pendingMerchantOrderCountProvider = FutureProvider.autoDispose<int>((ref) async {
  try {
    final page = await ref.read(merchantRepositoryProvider).orders(tab: 'pending');
    return page.counts['pending'] ?? page.page.total;
  } catch (_) {
    return 0;
  }
});

/// Teslim / ilan değişikliğinden sonra esnaf listelerini tazele.
void refreshMerchantData(WidgetRef ref) {
  ref.invalidate(merchantSummaryProvider);
  ref.invalidate(merchantOrdersProvider);
  ref.invalidate(merchantOrderProvider);
  ref.invalidate(merchantListingsProvider);
  ref.invalidate(merchantListingProvider);
  ref.invalidate(pendingMerchantOrderCountProvider);
}

// ---------------- Cihaz soyutlamaları (testte override edilir) ----------------

/// Fotoğraf seçici (kamera / galeri). Testte sahte yol döndüren bir alt sınıfla değiştir.
class PhotoPicker {
  const PhotoPicker();

  /// Seçilen dosyanın yolu; vazgeçilirse `null`. İzin reddinde [PlatformException] fırlayabilir.
  Future<String?> pick(ImageSource source) async {
    final file = await ImagePicker().pickImage(source: source, maxWidth: 1280, imageQuality: 80);
    return file?.path;
  }
}

final photoPickerProvider = Provider<PhotoPicker>((ref) => const PhotoPicker());

/// Harita karoları (OSM). Testte `false` → ağsız düz zemin.
final mapTilesEnabledProvider = Provider<bool>((ref) => true);

/// QR kamerası. Testte `false` → kamera açılmaz, "kamera yok" görünümü.
final qrScannerEnabledProvider = Provider<bool>((ref) => true);

// ---------------- Ekranlar arası durum ----------------

/// Basit değer tutucu (Riverpod 3'te StateProvider legacy).
class ValueNotifierState<T> extends Notifier<T> {
  ValueNotifierState(this._initial);
  final T _initial;
  @override
  T build() => _initial;
  void set(T value) => state = value;
}

/// E6.a / E6 "Teslim et" → E5: sipariş önceden seçili (kod girişi o siparişe gider).
final deliverPreselectProvider = NotifierProvider<ValueNotifierState<MerchantOrder?>, MerchantOrder?>(
  () => ValueNotifierState<MerchantOrder?>(null),
);

/// E4 → E4.a önizleme taslağı.
final listingPreviewDraftProvider = NotifierProvider<ValueNotifierState<ListingDraft?>, ListingDraft?>(
  () => ValueNotifierState<ListingDraft?>(null),
);

/// E3.a "Kopyala ve yeni ilan aç" → E4 (yeni) bu ilandan doldurulur.
final listingCopySourceProvider = NotifierProvider<ValueNotifierState<MerchantListing?>, MerchantListing?>(
  () => ValueNotifierState<MerchantListing?>(null),
);

/// E1 başvuru taslağı (adımlar ve E1.a şube formu arasında korunur).
class RegistrationDraft {
  const RegistrationDraft({
    this.displayName = '',
    this.legalName = '',
    this.vkn = '',
    this.iban = '',
    this.taxPlatePath,
    this.taxPlateUrl,
    this.logoPath,
    this.logoUrl,
    this.coverPath,
    this.coverUrl,
    this.branches = const [],
    this.removedBranchIds = const [],
    this.editingExisting = false,
  });

  final String displayName;
  final String legalName;
  final String vkn;
  final String iban;
  final String? taxPlatePath;
  final String? taxPlateUrl; // kayıtlı levha (düzeltme modu)
  final String? logoPath;
  final String? logoUrl;
  final String? coverPath;
  final String? coverUrl;
  final List<BranchInput> branches;
  final List<String> removedBranchIds;

  /// Reddedilen başvuruyu düzeltme (PATCH + şube uçları).
  final bool editingExisting;

  bool get hasTaxPlate => taxPlatePath != null || taxPlateUrl != null;

  RegistrationDraft copyWith({
    String? displayName,
    String? legalName,
    String? vkn,
    String? iban,
    String? taxPlatePath,
    bool clearTaxPlate = false,
    String? logoPath,
    String? coverPath,
    List<BranchInput>? branches,
    List<String>? removedBranchIds,
  }) => RegistrationDraft(
    displayName: displayName ?? this.displayName,
    legalName: legalName ?? this.legalName,
    vkn: vkn ?? this.vkn,
    iban: iban ?? this.iban,
    taxPlatePath: clearTaxPlate ? null : (taxPlatePath ?? this.taxPlatePath),
    taxPlateUrl: clearTaxPlate ? null : taxPlateUrl,
    logoPath: logoPath ?? this.logoPath,
    logoUrl: logoUrl,
    coverPath: coverPath ?? this.coverPath,
    coverUrl: coverUrl,
    branches: branches ?? this.branches,
    removedBranchIds: removedBranchIds ?? this.removedBranchIds,
    editingExisting: editingExisting,
  );

  factory RegistrationDraft.fromBusiness(OwnBusiness b) => RegistrationDraft(
    displayName: b.displayName,
    legalName: b.legalName ?? '',
    vkn: b.vkn ?? '',
    iban: b.iban ?? '',
    taxPlateUrl: b.taxPlateUrl,
    logoUrl: b.business.logoUrl,
    coverUrl: b.business.coverUrl,
    branches: b.branches.map(BranchInput.fromBranch).toList(),
    editingExisting: true,
  );

  BusinessRegistration toRegistration() => BusinessRegistration(
    displayName: displayName,
    legalName: legalName,
    vkn: vkn,
    iban: iban,
    taxPlatePath: taxPlatePath,
    logoPath: logoPath,
    coverPath: coverPath,
    branches: branches,
  );
}

class RegistrationDraftNotifier extends Notifier<RegistrationDraft> {
  @override
  RegistrationDraft build() => const RegistrationDraft();

  void update(RegistrationDraft Function(RegistrationDraft d) f) => state = f(state);
  void replace(RegistrationDraft d) => state = d;

  void upsertBranch(BranchInput b) {
    final exists = state.branches.any((x) => x.localId == b.localId);
    state = state.copyWith(
      branches: exists ? [for (final x in state.branches) x.localId == b.localId ? b : x] : [...state.branches, b],
    );
  }

  void removeBranch(String localId) {
    final b = state.branches.where((x) => x.localId == localId).firstOrNull;
    state = state.copyWith(
      branches: state.branches.where((x) => x.localId != localId).toList(),
      removedBranchIds: [...state.removedBranchIds, ?b?.serverId],
    );
  }

  void reset() => state = const RegistrationDraft();
}

final registrationDraftProvider = NotifierProvider<RegistrationDraftNotifier, RegistrationDraft>(
  RegistrationDraftNotifier.new,
);
