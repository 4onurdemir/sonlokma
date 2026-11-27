import '../../../core/models/domain.dart';

/// Esnaf uçları (E1–E9). Siparişlerde `qrToken`/`pinCode` ASLA gelmez.
/// Sözleşme §5/§6 dolunca yolları doğrula; işletme kaydı, ilan CRUD, teslim (QR/kod) ekranlarıyla eklenecek.
abstract interface class MerchantRepository {
  Future<List<Listing>> myListings();

  /// status: paid | delivered | no_show | disputed (null → hepsi)
  Future<Paginated<Order>> orders({String? status, int page = 1});
  Future<Order> order(String id);
}
