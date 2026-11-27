import '../core/discount.dart';

class ShopCart {
  const ShopCart({
    required this.shop,
    required this.items,
    required this.lineCount,
    required this.unitCount,
    required this.subtotal,
    required this.discountTotal,
    required this.taxTotal,
    required this.total,
    required this.canCheckout,
    required this.issues,
    required this.updatedAt,
  });

  final CartShop shop;
  final List<CartLine> items;
  final int lineCount;
  final int unitCount;
  final String subtotal;
  final String discountTotal;
  final String taxTotal;
  final String total;
  final bool canCheckout;
  final List<String> issues;
  final DateTime? updatedAt;

  factory ShopCart.fromJson(Map<String, dynamic> json) {
    final data = json['data'] is Map<String, dynamic>
        ? json['data'] as Map<String, dynamic>
        : json;
    final shop = data['shop'] is Map<String, dynamic>
        ? CartShop.fromJson(data['shop'] as Map<String, dynamic>)
        : const CartShop(id: 0, name: '');

    return ShopCart(
      shop: shop,
      items: (data['items'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(CartLine.fromJson)
          .toList(growable: false),
      lineCount: _asInt(data['line_count']),
      unitCount: _asInt(data['unit_count']),
      subtotal: _asMoney(data['subtotal']),
      discountTotal: _asMoney(data['discount_total']),
      taxTotal: _asMoney(data['tax_total']),
      total: _asMoney(data['total']),
      canCheckout: _asBool(data['can_checkout']),
      issues: _asIssues(data['issues']),
      updatedAt: data['updated_at'] is String
          ? DateTime.tryParse(data['updated_at'] as String)
          : null,
    );
  }

  bool get hasLineDiscount => items.any((item) => item.discountPercent > 0);

  DiscountPricing pricingFor(CartLine item) => DiscountPricing(
    unitPrice: double.tryParse(item.price) ?? 0,
    taxRate: double.tryParse(item.taxRate) ?? 0,
    qty: item.qty,
    discountPercent: item.discountPercent,
  );

  String get payableBeforeDiscount {
    if (!hasLineDiscount) return total;
    return items
        .fold<double>(0, (sum, item) => sum + pricingFor(item).gross)
        .toStringAsFixed(2);
  }

  String get payableDiscount {
    if (!hasLineDiscount) return discountTotal;
    return items
        .fold<double>(0, (sum, item) => sum + pricingFor(item).discount)
        .toStringAsFixed(2);
  }

  String get payableTotal {
    if (!hasLineDiscount) return total;
    return items
        .fold<double>(0, (sum, item) => sum + pricingFor(item).total)
        .toStringAsFixed(2);
  }

  ShopCart copyWith({List<CartLine>? items}) {
    return ShopCart(
      shop: shop,
      items: items ?? this.items,
      lineCount: lineCount,
      unitCount: unitCount,
      subtotal: subtotal,
      discountTotal: discountTotal,
      taxTotal: taxTotal,
      total: total,
      canCheckout: canCheckout,
      issues: issues,
      updatedAt: updatedAt,
    );
  }
}

class CartShop {
  const CartShop({required this.id, required this.name});

  final int id;
  final String name;

  factory CartShop.fromJson(Map<String, dynamic> json) => CartShop(
    id: _asInt(json['id']),
    name: json['name'] as String? ?? '',
  );
}

class CartLine {
  const CartLine({
    required this.productId,
    required this.name,
    required this.sku,
    required this.unit,
    required this.qty,
    required this.price,
    required this.taxRate,
    required this.subtotal,
    required this.tax,
    required this.total,
    required this.availableQty,
    required this.issue,
    this.discountPercent = 0,
    this.imageUrl,
  });

  final int productId;
  final String name;
  final String sku;
  final String unit;
  final int qty;
  final String price;
  final String taxRate;
  final String subtotal;
  final String tax;
  final String total;
  final int availableQty;
  final String? issue;
  final double discountPercent;
  final String? imageUrl;

  PriceQuote get quote => PriceQuote(
    originalUnit: inclusiveUnit(
      double.tryParse(price) ?? 0,
      double.tryParse(taxRate) ?? 0,
    ),
    percent: discountPercent,
    quantity: qty,
  );

  CartLine copyWith({double? discountPercent, String? imageUrl}) {
    return CartLine(
      productId: productId,
      name: name,
      sku: sku,
      unit: unit,
      qty: qty,
      price: price,
      taxRate: taxRate,
      subtotal: subtotal,
      tax: tax,
      total: total,
      availableQty: availableQty,
      issue: issue,
      discountPercent: discountPercent ?? this.discountPercent,
      imageUrl: imageUrl ?? this.imageUrl,
    );
  }

  factory CartLine.fromJson(Map<String, dynamic> json) => CartLine(
    productId: _asInt(json['product_id']),
    name: json['name'] as String? ?? '',
    sku: json['sku'] as String? ?? '',
    unit: json['unit'] as String? ?? '',
    qty: _asInt(json['qty']),
    price: _asMoney(json['price']),
    taxRate: _asMoney(json['tax_rate']),
    subtotal: _asMoney(json['subtotal']),
    tax: _asMoney(json['tax']),
    total: _asMoney(json['total']),
    availableQty: _asInt(json['available_qty']),
    issue: _issueText(json['issue']),
    discountPercent: _asPercent(
      json['discount_percent'] ?? json['discount_rate'],
    ),
    imageUrl: _firstText(json, const [
      'image_url',
      'image',
      'photo',
      'thumbnail',
    ]),
  );
}

bool _asBool(dynamic value) {
  if (value is bool) return value;
  if (value is num) return value != 0;
  if (value is String) {
    final text = value.trim().toLowerCase();
    return text == 'true' || text == '1' || text == 'yes';
  }
  return false;
}

int _asInt(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.round();
  if (value is String) return int.tryParse(value) ?? 0;
  return 0;
}

double _asPercent(dynamic value) {
  final number = switch (value) {
    num amount => amount.toDouble(),
    String amount => double.tryParse(amount.trim()) ?? 0,
    _ => 0.0,
  };
  if (number < 0 || number > 100) return 0;
  return PriceQuote.round2(number);
}

String? _firstText(Map<String, dynamic> json, List<String> keys) {
  for (final key in keys) {
    final value = json[key];
    if (value is String && value.trim().isNotEmpty) return value.trim();
  }
  return null;
}

String _asMoney(dynamic value) {
  if (value is String) return value;
  if (value is num) return value.toString();
  return '0';
}

String? _issueText(dynamic value) {
  if (value == null) return null;
  if (value is String) return value.trim().isEmpty ? null : value.trim();
  if (value is Map && value['message'] is String) {
    final message = (value['message'] as String).trim();
    return message.isEmpty ? null : message;
  }
  final text = value.toString().trim();
  return text.isEmpty ? null : text;
}

List<String> _asIssues(dynamic value) {
  if (value is! List) return const [];
  return value
      .map(_issueText)
      .whereType<String>()
      .toList(growable: false);
}
