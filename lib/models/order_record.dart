import 'package:flutter/material.dart';

import '../core/theme.dart';

enum OrderStatus {
  draft,
  pending,
  confirmed,
  processing,
  delivered,
  cancelled,
  failed,
  unknown,
}

extension OrderStatusX on OrderStatus {
  String get label {
    switch (this) {
      case OrderStatus.draft:
        return 'Draft';
      case OrderStatus.pending:
        return 'Pending';
      case OrderStatus.confirmed:
        return 'Confirmed';
      case OrderStatus.processing:
        return 'Processing';
      case OrderStatus.delivered:
        return 'Delivered';
      case OrderStatus.cancelled:
        return 'Cancelled';
      case OrderStatus.failed:
        return 'Failed';
      case OrderStatus.unknown:
        return 'Unknown';
    }
  }

  Color get color {
    switch (this) {
      case OrderStatus.draft:
        return AppColors.textSecondary;
      case OrderStatus.pending:
        return const Color(0xFFF9A825);
      case OrderStatus.confirmed:
        return const Color(0xFF1565C0);
      case OrderStatus.processing:
        return const Color(0xFF6A1B9A);
      case OrderStatus.delivered:
        return AppColors.primary;
      case OrderStatus.cancelled:
      case OrderStatus.failed:
        return const Color(0xFFC62828);
      case OrderStatus.unknown:
        return AppColors.textSecondary;
    }
  }

  IconData get icon {
    switch (this) {
      case OrderStatus.draft:
        return Icons.edit_note_rounded;
      case OrderStatus.pending:
        return Icons.hourglass_top_rounded;
      case OrderStatus.confirmed:
        return Icons.verified_rounded;
      case OrderStatus.processing:
        return Icons.sync_rounded;
      case OrderStatus.delivered:
        return Icons.local_shipping_rounded;
      case OrderStatus.cancelled:
        return Icons.cancel_rounded;
      case OrderStatus.failed:
        return Icons.error_outline_rounded;
      case OrderStatus.unknown:
        return Icons.help_outline_rounded;
    }
  }

  static OrderStatus fromApi(String? raw) {
    switch ((raw ?? '').trim().toLowerCase()) {
      case 'draft':
        return OrderStatus.draft;
      case 'pending':
      case 'submitted':
        return OrderStatus.pending;
      case 'confirmed':
        return OrderStatus.confirmed;
      case 'processing':
      case 'in_transit':
      case 'dispatched':
        return OrderStatus.processing;
      case 'delivered':
      case 'completed':
        return OrderStatus.delivered;
      case 'cancelled':
      case 'canceled':
        return OrderStatus.cancelled;
      case 'failed':
        return OrderStatus.failed;
      default:
        return OrderStatus.unknown;
    }
  }
}

class OrderPartyRef {
  const OrderPartyRef({required this.id, required this.name});

  final int id;
  final String name;

  factory OrderPartyRef.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const OrderPartyRef(id: 0, name: '');
    return OrderPartyRef(
      id: _toInt(json['id']),
      name: (json['name'] as String? ?? '').trim(),
    );
  }
}

class OrderItem {
  const OrderItem({
    required this.id,
    required this.productId,
    required this.name,
    required this.sku,
    required this.unit,
    required this.qty,
    required this.deliveredQty,
    required this.price,
    required this.taxRate,
    required this.discount,
    required this.subtotal,
    required this.tax,
    required this.total,
  });

  final int id;
  final int productId;
  final String name;
  final String sku;
  final String unit;
  final int qty;
  final int deliveredQty;
  final double price;
  final double taxRate;
  final double discount;
  final double subtotal;
  final double tax;
  final double total;

  factory OrderItem.fromJson(Map<String, dynamic> json) {
    return OrderItem(
      id: _toInt(json['id']),
      productId: _toInt(json['product_id']),
      name: (json['name'] as String? ?? '').trim(),
      sku: (json['sku'] as String? ?? '').trim(),
      unit: (json['unit'] as String? ?? '').trim(),
      qty: _toInt(json['qty']),
      deliveredQty: _toInt(json['delivered_qty']),
      price: _toDouble(json['price']),
      taxRate: _toDouble(json['tax_rate']),
      discount: _toDouble(json['discount']),
      subtotal: _toDouble(json['subtotal']),
      tax: _toDouble(json['tax']),
      total: _toDouble(json['total']),
    );
  }
}

class OrderRecord {
  const OrderRecord({
    required this.id,
    required this.number,
    required this.status,
    required this.rawStatus,
    required this.shop,
    required this.staff,
    required this.items,
    required this.subtotal,
    required this.discountTotal,
    required this.taxTotal,
    required this.total,
    required this.invoice,
    required this.remarks,
    required this.failureReason,
    required this.createdAt,
    required this.deliveredAt,
  });

  final int id;
  final String number;
  final OrderStatus status;
  final String rawStatus;
  final OrderPartyRef shop;
  final OrderPartyRef staff;
  final List<OrderItem> items;
  final double subtotal;
  final double discountTotal;
  final double taxTotal;
  final double total;
  final String? invoice;
  final String? remarks;
  final String? failureReason;
  final DateTime? createdAt;
  final DateTime? deliveredAt;

  int get itemCount => items.fold<int>(0, (sum, item) => sum + item.qty);

  factory OrderRecord.fromJson(Map<String, dynamic> json) {
    final statusRaw = (json['status'] as String? ?? '').trim();
    final items = (json['items'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(OrderItem.fromJson)
        .toList(growable: false);

    return OrderRecord(
      id: _toInt(json['id']),
      number: (json['number'] as String? ?? '').trim(),
      status: OrderStatusX.fromApi(statusRaw),
      rawStatus: statusRaw,
      shop: OrderPartyRef.fromJson(
        json['shop'] is Map<String, dynamic>
            ? json['shop'] as Map<String, dynamic>
            : null,
      ),
      staff: OrderPartyRef.fromJson(
        json['staff'] is Map<String, dynamic>
            ? json['staff'] as Map<String, dynamic>
            : null,
      ),
      items: items,
      subtotal: _toDouble(json['subtotal']),
      discountTotal: _toDouble(json['discount_total']),
      taxTotal: _toDouble(json['tax_total']),
      total: _toDouble(json['total']),
      invoice: _nullableText(json['invoice']),
      remarks: _nullableText(json['remarks']),
      failureReason: _nullableText(json['failure_reason']),
      createdAt: _toDateTime(json['created_at']),
      deliveredAt: _toDateTime(json['delivered_at']),
    );
  }
}

class OrderListResult {
  const OrderListResult({
    required this.items,
    required this.currentPage,
    required this.lastPage,
    required this.total,
  });

  final List<OrderRecord> items;
  final int currentPage;
  final int lastPage;
  final int total;

  bool get hasMore => currentPage < lastPage;

  factory OrderListResult.fromJson(Map<String, dynamic> json) {
    final meta = json['meta'] is Map<String, dynamic>
        ? json['meta'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final items = (json['data'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(OrderRecord.fromJson)
        .toList(growable: false);

    return OrderListResult(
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
