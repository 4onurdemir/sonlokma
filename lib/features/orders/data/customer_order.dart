import '../../../core/models/domain.dart';

/// Müşterinin verdiği puan (CustomerOrderDetail.rating).
class OrderRating {
  const OrderRating({this.foodScore, this.businessScore, this.comment});
  final int? foodScore;
  final int? businessScore;
  final String? comment;

  factory OrderRating.fromJson(Json j) => OrderRating(
    foodScore: asIntOrNull(j['food_score']),
    businessScore: asIntOrNull(j['business_score']),
    comment: j['comment'] as String?,
  );
}

/// Gelmeme sayacı (`no_show` durumunda): "Gelmeme sayın: 1/3".
class NoShowInfo {
  const NoShowInfo({required this.count, required this.threshold});
  final int count;
  final int threshold;

  factory NoShowInfo.fromJson(Json j) => NoShowInfo(count: asInt(j['count']), threshold: asInt(j['threshold'], 3));
}

/// Sözleşme §6 CustomerOrderDetail: Order + teslim sırları + düğme durumları.
/// Bütün müşteri `orders` uçları bunu döner.
class CustomerOrder {
  const CustomerOrder({
    required this.order,
    required this.pickupStart,
    required this.pickupEnd,
    this.qrVisible = false,
    this.qrAvailableAt,
    this.qrToken,
    this.pinCode,
    this.cancelDeadline,
    this.canCancel = false,
    this.canCheckIn = false,
    this.rating,
    this.noShow,
  });

  final Order order;
  final DateTime pickupStart;
  final DateTime pickupEnd;
  final bool qrVisible;
  final DateTime? qrAvailableAt;
  final String? qrToken;
  final String? pinCode;
  final DateTime? cancelDeadline;
  final bool canCancel;
  final bool canCheckIn;
  final OrderRating? rating;
  final NoShowInfo? noShow;

  String get id => order.id;
  String get status => order.status.value;
  bool get isPaid => status == 'paid';
  bool get isDelivered => status == 'delivered';
  bool get isRated => rating != null;
  bool get canRate => isDelivered && rating == null;
  bool get checkedIn => order.checkedInAt != null;

  /// Teslim aralığının içinde mi (cihaz saatine göre; QR'ı sunucu `qr_visible` ile açar).
  bool inWindow([DateTime? now]) {
    final n = now ?? DateTime.now();
    return !n.isBefore(pickupStart) && n.isBefore(pickupEnd);
  }

  factory CustomerOrder.fromJson(Json j) {
    final order = Order.fromJson(j);
    final listing = order.listing;
    return CustomerOrder(
      order: order,
      pickupStart: asDateOrNull(j['pickup_start']) ?? listing?.pickupStart ?? order.createdAt,
      pickupEnd: asDateOrNull(j['pickup_end']) ?? listing?.pickupEnd ?? order.createdAt,
      qrVisible: j['qr_visible'] == true,
      qrAvailableAt: asDateOrNull(j['qr_available_at']),
      qrToken: j['qr_token'] as String?,
      pinCode: j['pin_code'] as String?,
      cancelDeadline: asDateOrNull(j['cancel_deadline']),
      canCancel: j['can_cancel'] == true,
      canCheckIn: j['can_check_in'] == true,
      rating: asJsonOrNull(j['rating']) == null ? null : OrderRating.fromJson(asJsonOrNull(j['rating'])!),
      noShow: asJsonOrNull(j['no_show']) == null ? null : NoShowInfo.fromJson(asJsonOrNull(j['no_show'])!),
    );
  }
}

/// `POST /orders` gövdesi.
class PlaceOrderInput {
  const PlaceOrderInput({
    required this.listingId,
    required this.quantity,
    required this.bringsContainer,
    required this.allergenConsent,
    required this.cardNumber,
    required this.cardExpiry,
    required this.cardCvc,
    required this.cardHolder,
  });

  final String listingId;
  final int quantity;
  final bool bringsContainer;
  final bool allergenConsent;
  final String cardNumber;
  final String cardExpiry;
  final String cardCvc;
  final String cardHolder;

  Json toJson() => {
    'listing_id': listingId,
    'quantity': quantity,
    'brings_container': bringsContainer,
    'allergen_consent': allergenConsent,
    'card_number': cardNumber,
    'card_expiry': cardExpiry,
    'card_cvc': cardCvc,
    'card_holder': cardHolder,
  };
}

/// `POST /reports` gövdesi (M9).
class ReportInput {
  const ReportInput({
    required this.targetType,
    required this.targetId,
    required this.reason,
    this.description,
    this.orderId,
  });

  final String targetType; // listing | business
  final String targetId;
  final String reason;
  final String? description;
  final String? orderId;

  Json toJson() => {
    'target_type': targetType,
    'target_id': targetId,
    'reason': reason,
    'description': (description?.trim().isEmpty ?? true) ? null : description!.trim(),
    'order_id': orderId,
  };
}

/// ORDERS iş kuralı hata kodları (sözleşme §6).
abstract final class OrderErrorCode {
  static const cardDeclined = 'card_declined';
  static const outOfStock = 'out_of_stock';
  static const insufficientStock = 'insufficient_stock';
  static const listingUnavailable = 'listing_unavailable';
  static const businessUnavailable = 'business_unavailable';
  static const ownListing = 'own_listing';
  static const cancelWindowClosed = 'cancel_window_closed';
  static const notCancellable = 'not_cancellable';
  static const notActive = 'not_active';
  static const outsidePickupWindow = 'outside_pickup_window';
  static const tooFar = 'too_far';
  static const notRateable = 'not_rateable';
  static const alreadyRated = 'already_rated';
  static const alreadyReported = 'already_reported';
}
