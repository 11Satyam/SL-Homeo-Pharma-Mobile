class ExpenseCategoryOption {
  const ExpenseCategoryOption({
    required this.code,
    required this.name,
    required this.receiptRequired,
    required this.descriptionRequired,
    required this.maxAmount,
  });

  final String code;
  final String name;
  final bool receiptRequired;
  final bool descriptionRequired;
  final double? maxAmount;

  factory ExpenseCategoryOption.fromJson(Map<String, dynamic> json) {
    return ExpenseCategoryOption(
      code: (json['code'] as String? ?? '').trim(),
      name: (json['name'] as String? ?? '').trim(),
      receiptRequired: json['receipt_required'] == true,
      descriptionRequired: json['description_required'] == true,
      maxAmount: _toDoubleOrNull(json['max_amount']),
    );
  }
}

class ExpenseCategoryMeta {
  const ExpenseCategoryMeta({
    required this.maxAmount,
    required this.maxAgeDays,
  });

  final double? maxAmount;
  final int? maxAgeDays;

  factory ExpenseCategoryMeta.fromJson(Map<String, dynamic>? json) {
    if (json == null) {
      return const ExpenseCategoryMeta(maxAmount: null, maxAgeDays: null);
    }
    return ExpenseCategoryMeta(
      maxAmount: _toDoubleOrNull(json['max_amount']),
      maxAgeDays: _toIntOrNull(json['max_age_days']),
    );
  }
}

class ExpenseCategoryResult {
  const ExpenseCategoryResult({
    required this.categories,
    required this.meta,
  });

  final List<ExpenseCategoryOption> categories;
  final ExpenseCategoryMeta meta;

  factory ExpenseCategoryResult.fromJson(Map<String, dynamic> json) {
    final categories = (json['data'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(ExpenseCategoryOption.fromJson)
        .where((item) => item.code.isNotEmpty)
        .toList(growable: false);
    final meta = json['meta'] is Map<String, dynamic>
        ? ExpenseCategoryMeta.fromJson(json['meta'] as Map<String, dynamic>)
        : const ExpenseCategoryMeta(maxAmount: null, maxAgeDays: null);
    return ExpenseCategoryResult(categories: categories, meta: meta);
  }
}

double? _toDoubleOrNull(dynamic value) {
  if (value == null) return null;
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value.trim());
  return null;
}

int? _toIntOrNull(dynamic value) {
  if (value == null) return null;
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value.trim());
  return null;
}
