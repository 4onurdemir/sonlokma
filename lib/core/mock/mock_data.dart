import '../models/domain.dart';

/// Mock repository'lerin ortak örnek verisi (tasarımdaki içerik: İAÜ Avcılar kampüsü çevresi).
/// Gerçek API'de bu dosya kullanılmaz.
abstract final class MockIds {
  static const business = '01MOCKBUSINESS000000000001'; // Lale Pastanesi
  static const listing = '01MOCKLISTING0000000000001'; // Çikolatalı yaş pasta
  static const order = '01MOCKORDER000000000000001';
}

/// Kampüs merkezi (konumsuz modda harita buraya açılır).
const kMockCenterLat = 41.0040;
const kMockCenterLng = 28.7270;

abstract final class MockData {
  static DateTime _today(int h, [int m = 0]) {
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day, h, m);
  }

  static const _approved = LabeledValue('approved', 'Onaylandı');
  static const _active = LabeledValue('active', 'Yayında');
  static const _product = LabeledValue('product', 'Belli ürün');
  static const _surprise = LabeledValue('surprise', 'Sürpriz paket');

  static const categories = <FoodCategory>[
    FoodCategory(id: 'pastane-tatli', name: 'Pastane / tatlı', defaultWeightKg: 1.0),
    FoodCategory(id: 'firin-ekmek-pogaca', name: 'Fırın / ekmek-poğaça', defaultWeightKg: 0.8),
    FoodCategory(id: 'ev-yemegi-lokanta', name: 'Ev yemeği / lokanta', defaultWeightKg: 0.6),
    FoodCategory(id: 'kahvaltilik', name: 'Kahvaltılık', defaultWeightKg: 0.5),
    FoodCategory(id: 'meyve-sebze', name: 'Meyve-sebze', defaultWeightKg: 1.0),
    FoodCategory(id: 'market-paketli-urun', name: 'Market / paketli ürün', defaultWeightKg: 0.8),
    FoodCategory(id: 'diger', name: 'Diğer', defaultWeightKg: 0.5),
  ];

  static FoodCategory _cat(String id) => categories.firstWhere((c) => c.id == id);

  static const lale = Business(
    id: MockIds.business,
    displayName: 'Lale Pastanesi',
    description: 'Her sabah taze çıkan börek, poğaça ve pastalar. Gün sonunda kalanları indirimle paylaşıyoruz.',
    status: _approved,
    rating: Rating(average: 4.8, count: 23),
  );
  static const firuzkoy = Business(
    id: '01MOCKBUSINESS000000000002',
    displayName: 'Firuzköy Fırını',
    status: _approved,
    rating: Rating(average: 4.6, count: 17),
  );
  static const haciUsta = Business(
    id: '01MOCKBUSINESS000000000003',
    displayName: 'Hacı Usta Lokantası',
    status: _approved,
    rating: Rating(average: 4.7, count: 31),
  );
  static const kampusKahve = Business(
    id: '01MOCKBUSINESS000000000004',
    displayName: 'Kampüs Kahve Evi',
    status: _approved,
    rating: Rating(average: 4.5, count: 9),
  );

  static const laleBranch = Branch(
    id: '01MOCKBRANCH00000000000001',
    name: 'Cihangir şubesi',
    address: 'Cihangir Mah. Şehit Halil İbrahim Cad. No:14, Avcılar/İstanbul',
    district: 'Avcılar',
    phone: '0212 555 01 14',
    workingHours: 'Hafta içi 08:00–20:00, Cmt 09:00–18:00',
    lat: 41.0062,
    lng: 28.7301,
  );
  static const firuzkoyBranch = Branch(
    id: '01MOCKBRANCH00000000000002',
    name: 'Merkez',
    address: 'Firuzköy Bulvarı No:12, Avcılar/İstanbul',
    district: 'Avcılar',
    phone: '0212 555 00 00',
    lat: 41.0098,
    lng: 28.7225,
  );
  static const haciUstaBranch = Branch(
    id: '01MOCKBRANCH00000000000003',
    name: 'Merkez',
    address: 'Mustafa Kemal Paşa Mah. Reşitpaşa Cad. No:31, Avcılar/İstanbul',
    district: 'Avcılar',
    lat: 40.9969,
    lng: 28.7215,
  );
  static const kampusKahveBranch = Branch(
    id: '01MOCKBRANCH00000000000004',
    name: 'Kampüs',
    address: 'İAÜ Avcılar Kampüsü karşısı, Avcılar/İstanbul',
    district: 'Avcılar',
    lat: 41.0031,
    lng: 28.7262,
  );

  static List<Listing> get listings => [
    Listing(
      id: MockIds.listing,
      type: _product,
      title: 'Çikolatalı yaş pasta (8 kişilik)',
      description: 'Bugün üretildi, 8 dilim. Kremalı, bol çikolatalı.',
      oldPrice: 1000,
      price: 500,
      discountPercent: 50,
      stock: 2,
      soldCount: 1,
      pickupStart: _today(20),
      pickupEnd: _today(21),
      allergens: const [LabeledValue('gluten', 'Gluten'), LabeledValue('milk', 'Süt'), LabeledValue('egg', 'Yumurta')],
      containerDiscount: 5,
      status: _active,
      distanceM: 450,
      category: _cat('pastane-tatli'),
      branch: laleBranch,
      business: lale,
      createdAt: _today(17, 5),
    ),
    Listing(
      id: '01MOCKLISTING0000000000002',
      type: _surprise,
      title: 'Akşam fırın paketi',
      description: 'Gün içinde kalan ekmek, poğaça ve simitlerden karışık paket.',
      oldPrice: 220,
      price: 90,
      discountPercent: 59,
      stock: 2,
      pickupStart: _today(20, 30),
      pickupEnd: _today(22),
      allergens: const [LabeledValue('gluten', 'Gluten'), LabeledValue('sesame', 'Susam')],
      status: _active,
      distanceM: 750,
      category: _cat('firin-ekmek-pogaca'),
      branch: firuzkoyBranch,
      business: firuzkoy,
      createdAt: _today(16, 40),
    ),
    Listing(
      id: '01MOCKLISTING0000000000003',
      type: _product,
      title: 'Ev yemeği tabldot (kuru fasulye, pilav)',
      oldPrice: 260,
      price: 130,
      discountPercent: 50,
      stock: 5,
      soldCount: 3,
      pickupStart: _today(19, 30),
      pickupEnd: _today(21, 30),
      containerDiscount: 5,
      status: _active,
      distanceM: 1100,
      category: _cat('ev-yemegi-lokanta'),
      branch: haciUstaBranch,
      business: haciUsta,
      createdAt: _today(15),
    ),
    Listing(
      id: '01MOCKLISTING0000000000004',
      type: _product,
      title: 'Kruvasan ve poğaça (6 adet)',
      oldPrice: 210,
      price: 95,
      discountPercent: 55,
      stock: 4,
      pickupStart: _today(21),
      pickupEnd: _today(22, 30),
      allergens: const [LabeledValue('gluten', 'Gluten'), LabeledValue('milk', 'Süt')],
      status: _active,
      distanceM: 300,
      category: _cat('firin-ekmek-pogaca'),
      branch: kampusKahveBranch,
      business: kampusKahve,
      createdAt: _today(18),
    ),
    Listing(
      id: '01MOCKLISTING0000000000005',
      type: _product,
      title: 'Frambuazlı cheesecake dilim',
      oldPrice: 110,
      price: 55,
      discountPercent: 50,
      stock: 3,
      pickupStart: _today(20),
      pickupEnd: _today(21),
      allergens: const [LabeledValue('gluten', 'Gluten'), LabeledValue('milk', 'Süt')],
      status: _active,
      distanceM: 450,
      category: _cat('pastane-tatli'),
      branch: laleBranch,
      business: lale,
      createdAt: _today(17, 20),
    ),
  ];

  static Listing listingById(String id) => listings.firstWhere((l) => l.id == id, orElse: () => listings.first);

  static List<Business> get businesses => [
    _withBranches(lale, [laleBranch]),
    _withBranches(firuzkoy, [firuzkoyBranch]),
    _withBranches(haciUsta, [haciUstaBranch]),
    _withBranches(kampusKahve, [kampusKahveBranch]),
  ];

  static Business businessById(String id) => businesses.firstWhere((b) => b.id == id, orElse: () => businesses.first);

  static Business _withBranches(Business b, List<Branch> branches) => Business(
    id: b.id,
    displayName: b.displayName,
    logoUrl: b.logoUrl,
    coverUrl: b.coverUrl,
    description: b.description,
    status: b.status,
    rating: b.rating,
    branches: branches,
  );

  /// Müşteri siparişleri (qr_token + pin_code dolu).
  static List<Order> get customerOrders {
    final pasta = listingById(MockIds.listing);
    final tabldot = listingById('01MOCKLISTING0000000000003');
    return [
      Order(
        id: MockIds.order,
        publicCode: 'GS-7K2M',
        quantity: 1,
        unitPrice: 500,
        containerDiscount: 5,
        total: 495,
        commissionRate: 12,
        commissionAmount: 59.4,
        merchantNet: 435.6,
        status: const LabeledValue('paid', 'Teslim bekliyor', merchantLabel: 'Bekleyen'),
        escrow: const LabeledValue('held', 'Emanette'),
        cardLast4: '1111',
        bringsContainer: true,
        savedAmount: 500,
        savedKg: 1,
        createdAt: _today(18, 10),
        listing: pasta,
        business: lale,
        branch: laleBranch,
        qrToken: 'gs-mock-qr-7K2M',
        pinCode: '4829',
      ),
      Order(
        id: '01MOCKORDER000000000000002',
        publicCode: 'GS-3P9X',
        quantity: 1,
        unitPrice: 130,
        total: 130,
        commissionRate: 12,
        commissionAmount: 15.6,
        merchantNet: 114.4,
        status: const LabeledValue('delivered', 'Teslim alındı', merchantLabel: 'Teslim edildi'),
        escrow: const LabeledValue('released', 'Serbest'),
        cardLast4: '1111',
        savedAmount: 130,
        savedKg: 0.6,
        deliveredAt: _today(20).subtract(const Duration(days: 1)),
        createdAt: _today(18).subtract(const Duration(days: 1)),
        listing: tabldot,
        business: haciUsta,
        branch: haciUstaBranch,
        qrToken: 'gs-mock-qr-3P9X',
        pinCode: '1357',
      ),
    ];
  }

  /// Esnaf görünümü: qr_token / pin_code ASLA dönmez.
  static List<Order> get merchantOrders =>
      customerOrders.where((o) => o.business?.id == MockIds.business).map(_stripSecrets).toList();

  static Order _stripSecrets(Order o) => Order(
    id: o.id,
    publicCode: o.publicCode,
    quantity: o.quantity,
    unitPrice: o.unitPrice,
    containerDiscount: o.containerDiscount,
    total: o.total,
    commissionRate: o.commissionRate,
    commissionAmount: o.commissionAmount,
    merchantNet: o.merchantNet,
    status: o.status,
    escrow: o.escrow,
    cardLast4: o.cardLast4,
    bringsContainer: o.bringsContainer,
    containerConfirmed: o.containerConfirmed,
    checkedInAt: o.checkedInAt,
    checkInDistanceM: o.checkInDistanceM,
    deliveredAt: o.deliveredAt,
    cancelledAt: o.cancelledAt,
    savedAmount: o.savedAmount,
    savedKg: o.savedKg,
    createdAt: o.createdAt,
    listing: o.listing,
    business: o.business,
    branch: o.branch,
  );
}
