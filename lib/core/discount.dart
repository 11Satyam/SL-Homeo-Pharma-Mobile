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

/// Exclusive-price discount breakdown for cart / checkout API payloads.
class DiscountPricing {
  const DiscountPricing({
    required this.unitPrice,
    required this.taxRate,
    required this.qty,
    required this.discountPercent,
  });

  /// Selling price before tax (exclusive).
  final double unitPrice;
  final double taxRate;
  final int qty;
  final double discountPercent;

  double get gross => PriceQuote.round2(unitPrice * qty);

  double get discount =>
      PriceQuote.round2(gross * discountPercent.clamp(0, 100) / 100);

  double get subtotal {
    final value = PriceQuote.round2(gross - discount);
    return value < 0 ? 0 : value;
  }

  double get tax => PriceQuote.round2(subtotal * taxRate / 100);

  double get total => PriceQuote.round2(subtotal + tax);

  double get finalUnitPrice {
    if (qty <= 0) return 0;
    return PriceQuote.round2(subtotal / qty);
  }

  Map<String, dynamic> toApiFields() => {
    'discount_percent': PriceQuote.round2(discountPercent.clamp(0, 100)),
    'discount': discount.toStringAsFixed(2),
    'discount_amount': discount.toStringAsFixed(2),
    'price': unitPrice.toStringAsFixed(2),
    'unit_price': unitPrice.toStringAsFixed(2),
    'final_unit_price': finalUnitPrice.toStringAsFixed(2),
    'tax_rate': taxRate.toStringAsFixed(2),
    'subtotal': subtotal.toStringAsFixed(2),
    'tax': tax.toStringAsFixed(2),
    'total': total.toStringAsFixed(2),
  };
}

double inclusiveUnit(double sellingPrice, double taxRate) {
  if (sellingPrice <= 0) return 0;
  return PriceQuote.round2(sellingPrice * (1 + taxRate / 100));
}
