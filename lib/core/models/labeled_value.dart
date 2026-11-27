/// Sözleşmedeki enum şekli: `{"value": "paid", "label": "Teslim bekliyor", "merchant_label": "Bekleyen"}`.
/// İstemci `value`'ya göre dallanır, `label`'ı gösterir.
class LabeledValue {
  const LabeledValue(this.value, this.label, {this.merchantLabel});

  final String value;
  final String label;
  final String? merchantLabel;

  factory LabeledValue.fromJson(Object? json) {
    if (json is Map) {
      return LabeledValue(
        json['value']?.toString() ?? '',
        json['label']?.toString() ?? json['value']?.toString() ?? '',
        merchantLabel: json['merchant_label']?.toString(),
      );
    }
    // Sunucu düz dize dönerse (ör. eski uç) değeri etiket olarak kullan.
    final s = json?.toString() ?? '';
    return LabeledValue(s, s);
  }

  Map<String, dynamic> toJson() => {
    'value': value,
    'label': label,
    if (merchantLabel != null) 'merchant_label': merchantLabel,
  };

  @override
  bool operator ==(Object other) => other is LabeledValue && other.value == value;
  @override
  int get hashCode => value.hashCode;
  @override
  String toString() => value;
}
