/// JSON okuma yardımcıları (sunucu sayıları int/double karışık dönebilir).
typedef Json = Map<String, dynamic>;

double asDouble(Object? v, [double fallback = 0]) => v is num ? v.toDouble() : double.tryParse('$v') ?? fallback;
double? asDoubleOrNull(Object? v) => v == null ? null : (v is num ? v.toDouble() : double.tryParse('$v'));
int asInt(Object? v, [int fallback = 0]) => v is num ? v.toInt() : int.tryParse('$v') ?? fallback;
int? asIntOrNull(Object? v) => v == null ? null : (v is num ? v.toInt() : int.tryParse('$v'));
DateTime? asDateOrNull(Object? v) => v == null ? null : DateTime.tryParse('$v');
DateTime asDate(Object? v) => asDateOrNull(v) ?? DateTime.fromMillisecondsSinceEpoch(0);
Json? asJsonOrNull(Object? v) => v is Map ? v.cast<String, dynamic>() : null;
List<Json> asJsonList(Object? v) =>
    v is List ? v.whereType<Map>().map((e) => e.cast<String, dynamic>()).toList() : const [];
