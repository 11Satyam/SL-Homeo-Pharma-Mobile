/// Product-wise discount on the API unit price the customer pays (incl. GST).
class PriceQuote {
  const PriceQuote({
    required this.originalUnit,
    required this.percent,
    required this.quantity,
  });

  final double originalUnit;
  final double percent;
  final int quantity;

  double get discountPerUnit => round2(originalUnit * percent / 100);

  double get finalUnit {
    final value = round2(originalUnit - discountPerUnit);
    return value < 0 ? 0 : value;
  }

  double get discountAmount => round2(discountPerUnit * quantity);

  double get subtotalBefore => round2(originalUnit * quantity);

  double get lineTotal => round2(finalUnit * quantity);

  static double round2(double value) => (value * 100).roundToDouble() / 100;

  /// Empty input is 0%. Anything outside 0–100 is rejected.
  static double? parsePercent(String raw) {
    final text = raw.trim();
    if (text.isEmpty) return 0;
    final value = double.tryParse(text);
    if (value == null || value < 0 || value > 100) return null;
    return round2(value);
  }
}

double inclusiveUnit(double sellingPrice, double taxRate) {
  if (sellingPrice <= 0) return 0;
  return PriceQuote.round2(sellingPrice * (1 + taxRate / 100));
}
