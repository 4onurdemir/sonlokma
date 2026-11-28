import 'package:dio/dio.dart';

import '../../../core/api/api_client.dart';
import '../../../core/models/domain.dart';
import 'merchant_repository.dart';

/// Sözleşme §5 (CATALOG esnaf) + §6 (ORDERS esnaf) uçları.
class ApiMerchantRepository implements MerchantRepository {
  ApiMerchantRepository(this._api);
  final ApiClient _api;

  // ---------------- Özet / siparişler ----------------

  @override
  Future<MerchantSummary> summary() => _api.getData('/merchant/summary', MerchantSummary.fromJson);

  @override
  Future<CountedPage<MerchantOrder>> orders({
    required String tab,
    String range = 'all',
    String? branchId,
    int page = 1,
  }) async {
    final body = await _api.getJson(
      '/merchant/orders',
      query: {'tab': tab, 'range': range, 'branch_id': branchId, 'page': page, 'per_page': 20},
    );
    return CountedPage(page: Paginated.fromJson(body, MerchantOrder.fromJson), counts: parseCounts(body['counts']));
  }

  @override
  Future<MerchantOrder> order(String id) => _api.getData('/merchant/orders/$id', MerchantOrder.fromJson);

  Map<String, dynamic> _deliveryBody(String? qrToken, String? pinCode, String? orderId) => {
    'qr_token': ?qrToken,
    'pin_code': ?pinCode,
    'order_id': ?orderId,
  };

  @override
  Future<MerchantOrder> verifyDelivery({String? qrToken, String? pinCode, String? orderId}) async {
    final body = await _api.postJson('/merchant/deliveries/verify', body: _deliveryBody(qrToken, pinCode, orderId));
    return MerchantOrder.fromJson(asJsonOrNull(body['data']) ?? body);
  }

  @override
  Future<MerchantOrder> deliver({
    String? qrToken,
    String? pinCode,
    String? orderId,
    bool containerConfirmed = true,
  }) async {
    final body = await _api.postJson(
      '/merchant/deliveries',
      body: {..._deliveryBody(qrToken, pinCode, orderId), 'container_confirmed': containerConfirmed},
    );
    return MerchantOrder.fromJson(asJsonOrNull(body['data']) ?? body);
  }

  @override
  Future<MerchantOrder> rateCustomer(String orderId, {required int score, String? comment}) async {
    final body = await _api.postJson(
      '/merchant/orders/$orderId/rating',
      body: {'customer_score': score, if (comment != null && comment.trim().isNotEmpty) 'comment': comment.trim()},
    );
    return MerchantOrder.fromJson(asJsonOrNull(body['data']) ?? body);
  }

  // ---------------- İlanlar ----------------

  @override
  Future<CountedPage<MerchantListing>> listings({String status = 'active', int page = 1}) async {
    final body = await _api.getJson('/merchant/listings', query: {'status': status, 'page': page, 'per_page': 30});
    final meta = asJsonOrNull(body['meta']) ?? const {};
    return CountedPage(
      page: Paginated.fromJson(body, MerchantListing.fromJson),
      counts: parseCounts(meta['counts'] ?? body['counts']),
    );
  }

  @override
  Future<ListingResult> listing(String id) async =>
      ListingResult.fromBody(await _api.getJson('/merchant/listings/$id'));

  @override
  Future<ListingResult> createListing(ListingDraft draft) async =>
      ListingResult.fromBody(await _api.postMultipart('/merchant/listings', await _listingForm(draft)));

  @override
  Future<ListingResult> updateListing(String id, ListingDraft draft) async {
    final form = await _listingForm(draft, patch: true);
    return ListingResult.fromBody(await _api.postMultipart('/merchant/listings/$id', form));
  }

  @override
  Future<ListingResult> removeListing(String id) async =>
      ListingResult.fromBody(await _api.postJson('/merchant/listings/$id/remove'));

  @override
  Future<ListingPreview> previewListing(ListingDraft draft) async {
    final body = await _api.postJson('/merchant/listings/preview', body: draft.fields(preview: true));
    final data = asJsonOrNull(body['data']) ?? const {};
    final meta = asJsonOrNull(body['meta']) ?? const {};
    return ListingPreview(
      listing: Listing.fromJson(data),
      pricing: asJsonOrNull(data['pricing']) == null ? null : ListingPricing.fromJson(asJsonOrNull(data['pricing'])!),
      warnings: parseWarnings(meta['warnings']),
    );
  }

  Future<FormData> _listingForm(ListingDraft d, {bool patch = false}) async {
    final form = FormData();
    if (patch) form.fields.add(const MapEntry('_method', 'PATCH'));
    _addFields(form, d.fields());
    // Düzenlemede photos[] gönderilirse TÜM fotoğraflar değişir → yalnız yeni dosya seçildiyse gönder.
    for (final path in d.localPhotos) {
      form.files.add(MapEntry('photos[]', await MultipartFile.fromFile(path, filename: _name(path))));
    }
    return form;
  }

  // ---------------- İşletme / şubeler ----------------

  @override
  Future<OwnBusiness> business() => _api.getData('/merchant/business', OwnBusiness.fromJson);

  @override
  Future<OwnBusiness> registerBusiness(BusinessRegistration reg) async {
    final form = FormData();
    _addFields(form, reg.fields());
    await _addBusinessFiles(form, reg);
    for (var i = 0; i < reg.branches.length; i++) {
      reg.branches[i].fields().forEach((k, v) => form.fields.add(MapEntry('branches[$i][$k]', '$v')));
    }
    final body = await _api.postMultipart('/merchant/business', form);
    return OwnBusiness.fromJson(asJsonOrNull(body['data']) ?? body);
  }

  @override
  Future<OwnBusiness> updateBusiness(BusinessRegistration reg) async {
    final form = FormData()..fields.add(const MapEntry('_method', 'PATCH'));
    _addFields(form, reg.fields());
    await _addBusinessFiles(form, reg);
    final body = await _api.postMultipart('/merchant/business', form);
    return OwnBusiness.fromJson(asJsonOrNull(body['data']) ?? body);
  }

  @override
  Future<OwnBusiness> updateBusinessInfo(BusinessInfoUpdate update) async {
    final name = update.displayName?.trim();
    final description = update.description?.trim();
    final Json body;
    if (update.hasFiles) {
      // Multipart'ta boş metin sunucuda null'a çevrilir (açıklamayı siler).
      final form = FormData()
        ..fields.addAll([
          const MapEntry('_method', 'PATCH'),
          if (name != null) MapEntry('display_name', name),
          if (description != null) MapEntry('description', description),
        ]);
      for (final (key, path) in [('logo', update.logoPath), ('cover', update.coverPath)]) {
        if (path != null) form.files.add(MapEntry(key, await MultipartFile.fromFile(path, filename: _name(path))));
      }
      body = await _api.postMultipart('/merchant/business', form);
    } else {
      body = await _api.patchJson(
        '/merchant/business',
        body: {'display_name': ?name, if (description != null) 'description': description.isEmpty ? null : description},
      );
    }
    return OwnBusiness.fromJson(asJsonOrNull(body['data']) ?? body);
  }

  Future<void> _addBusinessFiles(FormData form, BusinessRegistration reg) async {
    for (final (key, path) in [('tax_plate', reg.taxPlatePath), ('logo', reg.logoPath), ('cover', reg.coverPath)]) {
      if (path != null) form.files.add(MapEntry(key, await MultipartFile.fromFile(path, filename: _name(path))));
    }
  }

  @override
  Future<Branch> createBranch(BranchInput input) async {
    final body = await _api.postJson('/merchant/branches', body: input.fields());
    return Branch.fromJson(asJsonOrNull(body['data']) ?? body);
  }

  @override
  Future<Branch> updateBranch(String id, BranchInput input) async {
    // Boş bırakılan çalışma saati null gider (silinir); `fields()` boşu hiç göndermez.
    final hours = input.workingHours?.trim();
    final body = await _api.patchJson(
      '/merchant/branches/$id',
      body: {...input.fields(), 'working_hours': hours == null || hours.isEmpty ? null : hours},
    );
    return Branch.fromJson(asJsonOrNull(body['data']) ?? body);
  }

  @override
  Future<void> deleteBranch(String id) async {
    await _api.deleteJson('/merchant/branches/$id');
  }

  // ---------------- yardımcılar ----------------

  static void _addFields(FormData form, Map<String, dynamic> fields) {
    fields.forEach((k, v) {
      if (v == null) return;
      if (v is List) {
        for (final e in v) {
          form.fields.add(MapEntry('$k[]', '$e'));
        }
      } else if (v is bool) {
        form.fields.add(MapEntry(k, v ? '1' : '0'));
      } else {
        form.fields.add(MapEntry(k, '$v'));
      }
    });
  }

  static String _name(String path) => path.split(RegExp(r'[\\/]')).last;
}
