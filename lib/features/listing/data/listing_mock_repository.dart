import '../../../core/api/api_exception.dart';
import '../../../core/mock/mock_data.dart';
import '../../../core/models/domain.dart';
import 'listing_repository.dart';

class MockListingRepository implements ListingRepository {
  MockListingRepository({this.latency = const Duration(milliseconds: 400)});
  final Duration latency;

  Future<void> _wait() => latency == Duration.zero ? Future.value() : Future<void>.delayed(latency);

  /// Tükendi örneği (M4 tükendi durumu, M5 geçmiş).
  static Listing soldOut() {
    final l = MockData.listingById('01MOCKLISTING0000000000002');
    return Listing(
      id: '01MOCKLISTING0000000000099',
      type: l.type,
      title: l.title,
      description: l.description,
      oldPrice: l.oldPrice,
      price: l.price,
      discountPercent: l.discountPercent,
      stock: 0,
      pickupStart: l.pickupStart,
      pickupEnd: l.pickupEnd,
      allergens: l.allergens,
      status: const LabeledValue('sold_out', 'Tükendi'),
      isPurchasable: false,
      distanceM: l.distanceM,
      category: l.category,
      branch: l.branch,
      business: l.business,
      createdAt: l.createdAt,
    );
  }

  @override
  Future<Listing> listing(String id, {double? lat, double? lng}) async {
    await _wait();
    if (id == '01MOCKLISTING0000000000099') return soldOut();
    return MockData.listingById(id);
  }

  @override
  Future<BusinessProfile> businessProfile(String id, {double? lat, double? lng}) async {
    await _wait();
    final b = MockData.businesses.where((x) => x.id == id).firstOrNull;
    if (b == null) {
      throw const ApiException(message: 'Aradığınız kayıt bulunamadı.', code: 'not_found', statusCode: 404);
    }
    final listings = MockData.listings.where((l) => l.business?.id == id).toList();
    final isLale = id == MockIds.business;
    return BusinessProfile(
      business: b,
      isVerified: true,
      district: b.branches.firstOrNull?.district,
      primaryCategory: listings.firstOrNull?.category,
      branches: [for (final br in b.branches) ProfileBranch(branch: br, distanceM: listings.firstOrNull?.distanceM)],
      stats: isLale
          ? const BusinessStats(savedKg: 124, totalSold: 310, cheapestSale: 15)
          : const BusinessStats(savedKg: 18.5, totalSold: 42, cheapestSale: 40),
      seller: isLale
          ? const SellerInfo(legalName: 'Lale Pastacılık Gıda Ltd. Şti.', vkn: '6080412337')
          : SellerInfo(legalName: '${b.displayName} Gıda Ltd. Şti.', vkn: '1234567890'),
      activeListingCount: listings.length,
      activeListings: listings,
      recentReviews: (await _reviews(id)).take(3).toList(),
    );
  }

  @override
  Future<Paginated<PastSale>> pastSales(String businessId, {int page = 1}) async {
    await _wait();
    final now = DateTime.now();
    final list = businessId == MockIds.business
        ? [
            PastSale(
              id: '01MOCKPAST0000000000000001',
              title: 'Frambuazlı cheesecake dilim',
              price: 45,
              oldPrice: 90,
              soldCount: 6,
              soldOn: now.subtract(const Duration(days: 15)),
              foodRating: const Rating(average: 4.9, count: 5),
            ),
            PastSale(
              id: '01MOCKPAST0000000000000002',
              title: 'Tereyağlı kurabiye (500 g)',
              price: 15,
              oldPrice: 30,
              soldCount: 12,
              soldOn: now.subtract(const Duration(days: 18)),
              foodRating: const Rating(average: 4.6, count: 8),
            ),
          ]
        : <PastSale>[];
    return Paginated.slice(list, page: page);
  }

  @override
  Future<Paginated<Review>> reviews(String businessId, {int page = 1}) async {
    await _wait();
    return Paginated.slice(await _reviews(businessId), page: page);
  }

  Future<List<Review>> _reviews(String businessId) async {
    if (businessId != MockIds.business) return const [];
    final now = DateTime.now();
    return [
      Review(
        id: '01MOCKREVIEW00000000000001',
        foodScore: 5,
        businessScore: 5,
        comment: 'Pasta tazeydi, kutusu bile hazırdı. Kabımı getirdim, indirimi hemen yaptılar.',
        createdAt: now.subtract(const Duration(days: 2)),
        authorName: 'Mert K.',
        authorInitials: 'MK',
        listingTitle: 'Çikolatalı yaş pasta (8 kişilik)',
      ),
      Review(
        id: '01MOCKREVIEW00000000000002',
        foodScore: 4,
        businessScore: 5,
        comment: "Sürpriz kutudan 3 dilim pasta ve kurabiye çıktı, 150 TL'ye çok iyi.",
        createdAt: now.subtract(const Duration(days: 6)),
        authorName: 'Zeynep A.',
        authorInitials: 'ZA',
      ),
    ];
  }
}
