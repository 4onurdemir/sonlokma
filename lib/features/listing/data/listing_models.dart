import '../../../core/models/domain.dart';

/// `GET /businesses/{id}` (M5) — Business + profil blokları (sözleşme §5).
class BusinessProfile {
  const BusinessProfile({
    required this.business,
    this.isVerified = false,
    this.isServing = true,
    this.district,
    this.primaryCategory,
    this.branches = const [],
    this.stats = const BusinessStats(),
    this.seller,
    this.activeListingCount = 0,
    this.activeListings = const [],
    this.recentReviews = const [],
  });

  final Business business;
  final bool isVerified;
  final bool isServing;
  final String? district;
  final FoodCategory? primaryCategory;
  final List<ProfileBranch> branches;
  final BusinessStats stats;
  final SellerInfo? seller;
  final int activeListingCount;
  final List<Listing> activeListings;
  final List<Review> recentReviews;

  String get id => business.id;
  String get name => business.displayName;

  factory BusinessProfile.fromJson(Json j) => BusinessProfile(
    business: Business.fromJson({...j, 'branches': const []}),
    isVerified: j['is_verified'] == true,
    isServing: j['is_serving'] != false,
    district: j['district'] as String?,
    primaryCategory: asJsonOrNull(j['primary_category']) == null
        ? null
        : FoodCategory.fromJson(asJsonOrNull(j['primary_category'])!),
    branches: asJsonList(j['branches']).map(ProfileBranch.fromJson).toList(),
    stats: asJsonOrNull(j['stats']) == null ? const BusinessStats() : BusinessStats.fromJson(asJsonOrNull(j['stats'])!),
    seller: asJsonOrNull(j['seller']) == null ? null : SellerInfo.fromJson(asJsonOrNull(j['seller'])!),
    activeListingCount: asInt(j['active_listing_count']),
    activeListings: asJsonList(j['active_listings']).map(Listing.fromJson).toList(),
    recentReviews: asJsonList(j['recent_reviews']).map(Review.fromJson).toList(),
  );
}

/// Şube + (konum verildiyse) uzaklık.
class ProfileBranch {
  const ProfileBranch({required this.branch, this.distanceM});
  final Branch branch;
  final int? distanceM;

  factory ProfileBranch.fromJson(Json j) =>
      ProfileBranch(branch: Branch.fromJson(j), distanceM: asIntOrNull(j['distance_m']));
}

class BusinessStats {
  const BusinessStats({this.savedKg = 0, this.totalSold = 0, this.cheapestSale});
  final double savedKg;
  final int totalSold;
  final double? cheapestSale;

  factory BusinessStats.fromJson(Json j) => BusinessStats(
    savedKg: asDouble(j['saved_kg']),
    totalSold: asInt(j['total_sold']),
    cheapestSale: asDoubleOrNull(j['cheapest_sale']),
  );
}

class SellerInfo {
  const SellerInfo({this.legalName, this.vkn, this.taxOffice});
  final String? legalName;
  final String? vkn;
  final String? taxOffice;

  factory SellerInfo.fromJson(Json j) => SellerInfo(
    legalName: j['legal_name'] as String?,
    vkn: j['vkn'] as String?,
    taxOffice: j['tax_office'] as String?,
  );
}

/// `GET /businesses/{id}/past-sales` satırı.
class PastSale {
  const PastSale({
    required this.id,
    required this.title,
    this.photoUrl,
    required this.price,
    this.oldPrice,
    this.soldCount = 0,
    this.soldOn,
    this.foodRating,
  });

  final String id;
  final String title;
  final String? photoUrl;
  final double price;
  final double? oldPrice;
  final int soldCount;
  final DateTime? soldOn;
  final Rating? foodRating;

  factory PastSale.fromJson(Json j) => PastSale(
    id: '${j['id']}',
    title: '${j['title'] ?? ''}',
    photoUrl: j['photo_url'] as String?,
    price: asDouble(j['price']),
    oldPrice: asDoubleOrNull(j['old_price']),
    soldCount: asInt(j['sold_count']),
    soldOn: asDateOrNull(j['sold_on']),
    foodRating: asJsonOrNull(j['food_rating']) == null ? null : Rating.fromJson(asJsonOrNull(j['food_rating'])!),
  );
}

/// Review (M5 değerlendirmeler).
class Review {
  const Review({
    required this.id,
    this.foodScore,
    this.businessScore,
    this.comment,
    required this.createdAt,
    required this.authorName,
    required this.authorInitials,
    this.listingTitle,
  });

  final String id;
  final int? foodScore;
  final int? businessScore;
  final String? comment;
  final DateTime createdAt;
  final String authorName;
  final String authorInitials;
  final String? listingTitle;

  factory Review.fromJson(Json j) {
    final author = asJsonOrNull(j['author']) ?? const {};
    return Review(
      id: '${j['id']}',
      foodScore: asIntOrNull(j['food_score']),
      businessScore: asIntOrNull(j['business_score']),
      comment: j['comment'] as String?,
      createdAt: asDate(j['created_at']),
      authorName: '${author['name'] ?? ''}',
      authorInitials: '${author['initials'] ?? ''}',
      listingTitle: j['listing_title'] as String?,
    );
  }
}
