class Product {
  const Product({
    required this.id,
    required this.name,
    required this.sku,
    required this.category,
    required this.unit,
    required this.sellingPrice,
    required this.taxRate,
    required this.priceInclTax,
    required this.availableQty,
    required this.tracking,
    this.imageUrl,
  });

  final int id;
  final String name;
  final String sku;
  final String category;
  final String unit;
  final double sellingPrice;
  final double taxRate;
  final double priceInclTax;
  final int availableQty;
  final String tracking;
  final String? imageUrl;

  /// Stock is only meaningful when the product is tracked by quantity.
  bool get tracksStock => tracking == 'quantity';
  bool get inStock => !tracksStock || availableQty > 0;

  factory Product.fromJson(Map<String, dynamic> json) {
    final sellingPrice = _toDouble(json['selling_price']);
    final taxRate = _toDouble(json['tax_rate']);
    return Product(
      id: _toInt(json['id']),
      name: json['name'] as String? ?? '',
      sku: json['sku'] as String? ?? '',
      category: json['category'] as String? ?? '',
      unit: json['unit'] as String? ?? '',
      sellingPrice: sellingPrice,
      taxRate: taxRate,
      priceInclTax: json['price_incl_tax'] == null
          ? sellingPrice * (1 + taxRate / 100)
          : _toDouble(json['price_incl_tax']),
      availableQty: _toInt(json['available_qty']),
      tracking: json['tracking'] as String? ?? '',
      imageUrl: _firstText(json, const [
        'image_url',
        'image',
        'photo',
        'thumbnail',
      ]),
    );
  }

  @override
  bool operator ==(Object other) => other is Product && other.id == id;

  @override
  int get hashCode => id.hashCode;
}

class ProductListResult {
  const ProductListResult({
    required this.products,
    required this.currentPage,
    required this.lastPage,
    required this.total,
    required this.categories,
  });

  final List<Product> products;
  final int currentPage;
  final int lastPage;
  final int total;
  final List<String> categories;

  bool get hasMore => currentPage < lastPage;

  factory ProductListResult.fromJson(Map<String, dynamic> json) {
    final meta = json['meta'] is Map<String, dynamic>
        ? json['meta'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final filters = json['filters'] is Map<String, dynamic>
        ? json['filters'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final products = (json['data'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(Product.fromJson)
        .toList(growable: false);

    return ProductListResult(
      products: products,
      currentPage: _toInt(meta['current_page'], fallback: 1),
      lastPage: _toInt(meta['last_page'], fallback: 1),
      total: _toInt(meta['total'], fallback: products.length),
      categories: (filters['categories'] as List<dynamic>? ?? const [])
          .whereType<String>()
          .toList(growable: false),
    );
  }
}

int _toInt(dynamic value, {int fallback = 0}) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value) ?? fallback;
  return fallback;
}

String? _firstText(Map<String, dynamic> json, List<String> keys) {
  for (final key in keys) {
    final value = json[key];
    if (value is String && value.trim().isNotEmpty) return value.trim();
  }
  return null;
}

double _toDouble(dynamic value) {
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value) ?? 0;
  return 0;
}
