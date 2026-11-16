class CollectionShop {
  const CollectionShop({required this.id, required this.name});

  final int id;
  final String name;

  factory CollectionShop.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const CollectionShop(id: 0, name: '');
    return CollectionShop(
      id: _toInt(json['id']),
      name: (json['name'] as String? ?? '').trim(),
    );
  }
}

class CollectionRecord {
  const CollectionRecord({
    required this.id,
    required this.receiptNumber,
    required this.shop,
    required this.amount,
    required this.method,
    required this.reference,
    required this.remarks,
    required this.status,
    required this.verified,
    required this.verifiedAt,
    required this.collectedAt,
    required this.recordedAt,
  });

  final int id;
  final String receiptNumber;
  final CollectionShop shop;
  final double amount;
  final String method;
  final String? reference;
  final String? remarks;
  final String status;
  final bool verified;
  final DateTime? verifiedAt;
  final DateTime? collectedAt;
  final DateTime? recordedAt;

  String get methodLabel {
    final value = method.trim();
    if (value.isEmpty) return '—';
    return value
        .replaceAll('_', ' ')
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .map(
          (part) =>
              '${part[0].toUpperCase()}${part.substring(1).toLowerCase()}',
        )
        .join(' ');
  }

  String get statusLabel {
    final value = status.trim();
    if (value.isEmpty) return 'Unknown';
    return value
        .replaceAll('_', ' ')
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .map(
          (part) =>
              '${part[0].toUpperCase()}${part.substring(1).toLowerCase()}',
        )
        .join(' ');
  }

  factory CollectionRecord.fromJson(Map<String, dynamic> json) {
    return CollectionRecord(
      id: _toInt(json['id']),
      receiptNumber: (json['receipt_number'] as String? ?? '').trim(),
      shop: CollectionShop.fromJson(
        json['shop'] is Map<String, dynamic>
            ? json['shop'] as Map<String, dynamic>
            : null,
      ),
      amount: _toDouble(json['amount']),
      method: (json['method'] as String? ?? '').trim(),
      reference: _nullableText(json['reference']),
      remarks: _nullableText(json['remarks']),
      status: (json['status'] as String? ?? '').trim(),
      verified: json['verified'] == true,
      verifiedAt: _toDateTime(json['verified_at']),
      collectedAt: _toDateTime(json['collected_at']),
      recordedAt: _toDateTime(json['recorded_at']),
    );
  }
}

class CollectionRecordListResult {
  const CollectionRecordListResult({
    required this.items,
    required this.currentPage,
    required this.lastPage,
    required this.total,
  });

  final List<CollectionRecord> items;
  final int currentPage;
  final int lastPage;
  final int total;

  bool get hasMore => currentPage < lastPage;

  factory CollectionRecordListResult.fromJson(Map<String, dynamic> json) {
    final meta = json['meta'] is Map<String, dynamic>
        ? json['meta'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final items = (json['data'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(CollectionRecord.fromJson)
        .toList(growable: false);

    return CollectionRecordListResult(
      items: items,
      currentPage: _toInt(meta['current_page'], fallback: 1),
      lastPage: _toInt(meta['last_page'], fallback: 1),
      total: _toInt(meta['total'], fallback: items.length),
    );
  }
}

int _toInt(dynamic value, {int fallback = 0}) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value) ?? fallback;
  return fallback;
}

double _toDouble(dynamic value) {
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value) ?? 0;
  return 0;
}

String? _nullableText(dynamic value) {
  if (value is! String) return null;
  final text = value.trim();
  return text.isEmpty ? null : text;
}

DateTime? _toDateTime(dynamic value) {
  if (value is! String || value.trim().isEmpty) return null;
  return DateTime.tryParse(value.trim())?.toLocal();
}
