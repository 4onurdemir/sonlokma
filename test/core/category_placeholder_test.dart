import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gunsonu/core/mock/mock_data.dart';
import 'package:gunsonu/features/discover/presentation/widgets/listing_card.dart';
import 'package:gunsonu/features/merchant/presentation/widgets/merchant_widgets.dart';

void main() {
  // Sunucunun döndüğü gerçek slug'lar (GET /categories).
  test('esnaf yer tutucu ikonu sunucu slug\'larıyla eşleşir', () {
    expect(categoryIcon('pastane-tatli'), Icons.cake_rounded);
    expect(categoryIcon('firin-ekmek-pogaca'), Icons.bakery_dining_rounded);
    expect(categoryIcon('ev-yemegi-lokanta'), Icons.ramen_dining_rounded);
    expect(categoryIcon('market-paketli-urun'), Icons.local_grocery_store_rounded);
    expect(categoryIcon('diger'), Icons.restaurant_rounded);
  });

  testWidgets('fotoğrafsız ilan kartı kategori emojisini gösterir', (tester) async {
    final listing = MockData.listings.firstWhere((l) => l.category?.id == 'pastane-tatli' && l.photos.isEmpty);
    await tester.pumpWidget(
      MaterialApp(
        home: SizedBox(width: 160, height: 120, child: ListingPhoto(listing: listing)),
      ),
    );
    expect(find.text('🎂'), findsOneWidget);
  });
}
