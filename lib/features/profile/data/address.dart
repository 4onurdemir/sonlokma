import '../../../core/models/domain.dart';

/// Adres (M11.a/b, eve dönüş noktası). label: home | work | other.
class Address {
  const Address({
    required this.id,
    required this.label,
    required this.title,
    required this.lat,
    required this.lng,
    this.addressText,
  });

  final String id;
  final LabeledValue label;
  final String title;
  final double lat;
  final double lng;
  final String? addressText;

  factory Address.fromJson(Json j) => Address(
    id: '${j['id']}',
    label: LabeledValue.fromJson(j['label']),
    title: '${j['title'] ?? ''}',
    lat: asDouble(j['lat']),
    lng: asDouble(j['lng']),
    addressText: j['address_text'] as String?,
  );

  Json toJson() => {'label': label.value, 'title': title, 'lat': lat, 'lng': lng, 'address_text': addressText};
}
