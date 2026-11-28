import '../../../core/models/domain.dart';
import 'merchant_models.dart';

export 'merchant_models.dart';

/// Esnaf uçları (E1–E9; E8 analitiği ayrı). Sözleşme §5 "Esnaf" + §6 ORDERS esnaf uçları.
/// Siparişlerde `qrToken`/`pinCode` ASLA gelmez.
abstract interface class MerchantRepository {
  // ---- Özet ve siparişler (§6) ----
  /// GET /merchant/summary
  Future<MerchantSummary> summary();

  /// GET /merchant/orders?tab=pending|delivered|no_show|disputed&range=today|week|all&branch_id=&page=
  Future<CountedPage<MerchantOrder>> orders({
    required String tab,
    String range = 'all',
    String? branchId,
    int page = 1,
  });

  /// GET /merchant/orders/{order}
  Future<MerchantOrder> order(String id);

  /// POST /merchant/deliveries/verify — `qrToken` ya da `pinCode` (+ `orderId`).
  Future<MerchantOrder> verifyDelivery({String? qrToken, String? pinCode, String? orderId});

  /// POST /merchant/deliveries — "Teslim ettim".
  Future<MerchantOrder> deliver({String? qrToken, String? pinCode, String? orderId, bool containerConfirmed = true});

  /// POST /merchant/orders/{order}/rating
  Future<MerchantOrder> rateCustomer(String orderId, {required int score, String? comment});

  // ---- İlanlar (§5) ----
  /// GET /merchant/listings?status=active|past
  Future<CountedPage<MerchantListing>> listings({String status = 'active', int page = 1});

  /// GET /merchant/listings/{listing}
  Future<ListingResult> listing(String id);

  /// POST /merchant/listings (multipart)
  Future<ListingResult> createListing(ListingDraft draft);

  /// POST /merchant/listings/{listing} + `_method=PATCH` (multipart)
  Future<ListingResult> updateListing(String id, ListingDraft draft);

  /// POST /merchant/listings/{listing}/remove
  Future<ListingResult> removeListing(String id);

  /// POST /merchant/listings/preview (JSON, fotoğrafsız)
  Future<ListingPreview> previewListing(ListingDraft draft);

  // ---- İşletme ve şubeler (§5) ----
  /// GET /merchant/business
  Future<OwnBusiness> business();

  /// POST /merchant/business (multipart, şubelerle)
  Future<OwnBusiness> registerBusiness(BusinessRegistration reg);

  /// POST /merchant/business + `_method=PATCH` (şubesiz; reddedilen başvuruyu düzelt)
  Future<OwnBusiness> updateBusiness(BusinessRegistration reg);

  /// PATCH /merchant/business (E9.a; dosya varsa multipart POST + `_method=PATCH`). Yalnız değişen alanlar:
  /// `display_name`, `description`, `logo`, `cover`. Unvan/VKN/IBAN onaylı işletmede kilitli, burada yok.
  Future<OwnBusiness> updateBusinessInfo(BusinessInfoUpdate update);

  /// POST /merchant/branches
  Future<Branch> createBranch(BranchInput input);

  /// PATCH /merchant/branches/{branch}
  Future<Branch> updateBranch(String id, BranchInput input);

  /// DELETE /merchant/branches/{branch}
  Future<void> deleteBranch(String id);
}
