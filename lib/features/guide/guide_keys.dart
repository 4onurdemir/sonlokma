import 'package:flutter/widgets.dart';

import 'presentation/coach_marks.dart';

/// Coach mark hedefleri. Bir GlobalKey aynı anda tek widget'ta durabilir:
/// [listingCard] yalnız İLK ilan kartına verilir.
abstract final class GuideKeys {
  // Müşteri
  static final discoverSearch = GlobalKey(debugLabel: 'guide.discoverSearch');
  static final listingCard = GlobalKey(debugLabel: 'guide.listingCard');
  static final locationHeader = GlobalKey(debugLabel: 'guide.locationHeader');
  static final ordersTab = GlobalKey(debugLabel: 'guide.ordersTab');

  // Esnaf
  static final createListing = GlobalKey(debugLabel: 'guide.createListing');
  static final deliverTab = GlobalKey(debugLabel: 'guide.deliverTab');
  static final businessTab = GlobalKey(debugLabel: 'guide.businessTab');
}

List<CoachStep> customerCoachSteps() => [
  CoachStep(key: GuideKeys.discoverSearch, title: 'Ara ve filtrele', body: 'Aradığın ürünü ya da dükkânı buradan bul.'),
  CoachStep(key: GuideKeys.listingCard, title: 'Bir ilana dokun', body: 'İçerik, fiyat ve teslim saatini görürsün.'),
  CoachStep(key: GuideKeys.locationHeader, title: 'Konum', body: 'Konumunu buradan değiştir.'),
  CoachStep(key: GuideKeys.ordersTab, title: 'Siparişlerim', body: 'Siparişlerin ve teslim kodun burada.'),
];

List<CoachStep> merchantCoachSteps() => [
  CoachStep(key: GuideKeys.createListing, title: 'İlan oluştur', body: 'Bugün kalan ürünleri ekle.'),
  CoachStep(key: GuideKeys.deliverTab, title: 'Teslim et', body: 'Müşterinin QR\'ını okut ya da kodunu gir.'),
  CoachStep(key: GuideKeys.businessTab, title: 'İşletmem', body: 'Şube, saat ve bilgilerini düzenle.'),
];
