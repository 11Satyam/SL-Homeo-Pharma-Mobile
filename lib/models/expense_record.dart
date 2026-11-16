import 'package:flutter/material.dart';

import '../core/theme.dart';
import 'expense.dart';

enum ExpenseRecordStatus { submitted, approved, rejected, unknown }

extension ExpenseRecordStatusX on ExpenseRecordStatus {
  String get apiValue {
    switch (this) {
      case ExpenseRecordStatus.submitted:
        return 'submitted';
      case ExpenseRecordStatus.approved:
        return 'approved';
      case ExpenseRecordStatus.rejected:
        return 'rejected';
      case ExpenseRecordStatus.unknown:
        return '';
    }
  }

  String get label {
    switch (this) {
      case ExpenseRecordStatus.submitted:
        return 'Submitted';
      case ExpenseRecordStatus.approved:
        return 'Approved';
      case ExpenseRecordStatus.rejected:
        return 'Rejected';
      case ExpenseRecordStatus.unknown:
        return 'Unknown';
    }
  }

  Color get color {
    switch (this) {
      case ExpenseRecordStatus.submitted:
        return const Color(0xFFF9A825);
      case ExpenseRecordStatus.approved:
        return AppColors.primary;
      case ExpenseRecordStatus.rejected:
        return const Color(0xFFC62828);
      case ExpenseRecordStatus.unknown:
        return AppColors.textSecondary;
    }
  }

  IconData get icon {
    switch (this) {
      case ExpenseRecordStatus.submitted:
        return Icons.hourglass_top_rounded;
      case ExpenseRecordStatus.approved:
        return Icons.check_circle_rounded;
      case ExpenseRecordStatus.rejected:
        return Icons.cancel_rounded;
      case ExpenseRecordStatus.unknown:
        return Icons.help_outline_rounded;
    }
  }

  static ExpenseRecordStatus fromApi(String? raw) {
    switch ((raw ?? '').trim().toLowerCase()) {
      case 'submitted':
      case 'pending':
        return ExpenseRecordStatus.submitted;
      case 'approved':
        return ExpenseRecordStatus.approved;
      case 'rejected':
        return ExpenseRecordStatus.rejected;
      default:
        return ExpenseRecordStatus.unknown;
    }
  }
}

class ExpenseRecord {
  const ExpenseRecord({
    required this.id,
    required this.category,
    required this.amount,
    required this.expenseDate,
    required this.description,
    required this.hasReceipt,
    required this.status,
    required this.reviewNote,
    required this.reviewedAt,
    required this.submittedAt,
    required this.rawCategory,
    required this.rawStatus,
  });

  final int id;
  final ExpenseCategory? category;
  final double amount;
  final DateTime? expenseDate;
  final String description;
  final bool hasReceipt;
  final ExpenseRecordStatus status;
  final String? reviewNote;
  final DateTime? reviewedAt;
  final DateTime? submittedAt;
  final String rawCategory;
  final String rawStatus;

  String get categoryLabel =>
      category?.shortTitle ??
      (rawCategory.isEmpty
          ? 'Expense'
          : rawCategory.replaceAll('_', ' '));

  IconData get categoryIcon =>
      category?.icon ?? Icons.receipt_long_rounded;

  Color get categoryAccent =>
      category?.accent ?? AppColors.primary;

  factory ExpenseRecord.fromJson(Map<String, dynamic> json) {
    final categoryRaw = (json['category'] as String? ?? '').trim();
    final statusRaw = (json['status'] as String? ?? '').trim();
    return ExpenseRecord(
      id: _toInt(json['id']),
      category: ExpenseCategoryX.fromId(categoryRaw),
      amount: _toDouble(json['amount']),
      expenseDate: _toDate(json['expense_date']),
      description: (json['description'] as String? ?? '').trim(),
      hasReceipt: json['has_receipt'] == true,
      status: ExpenseRecordStatusX.fromApi(statusRaw),
      reviewNote: _nullableText(json['review_note']),
      reviewedAt: _toDateTime(json['reviewed_at']),
      submittedAt: _toDateTime(json['submitted_at']),
      rawCategory: categoryRaw,
      rawStatus: statusRaw,
    );
  }
}

class ExpenseRecordListResult {
  const ExpenseRecordListResult({
    required this.items,
    required this.currentPage,
    required this.lastPage,
    required this.total,
  });

  final List<ExpenseRecord> items;
  final int currentPage;
  final int lastPage;
  final int total;

  bool get hasMore => currentPage < lastPage;

  factory ExpenseRecordListResult.fromJson(Map<String, dynamic> json) {
    final meta = json['meta'] is Map<String, dynamic>
        ? json['meta'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final items = (json['data'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(ExpenseRecord.fromJson)
        .toList(growable: false);

    return ExpenseRecordListResult(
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

DateTime? _toDate(dynamic value) {
  if (value is! String || value.trim().isEmpty) return null;
  return DateTime.tryParse(value.trim());
}

DateTime? _toDateTime(dynamic value) {
  if (value is! String || value.trim().isEmpty) return null;
  return DateTime.tryParse(value.trim())?.toLocal();
}
