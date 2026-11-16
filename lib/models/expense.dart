import 'package:flutter/material.dart';

import '../core/expense_rates.dart';
import '../core/theme.dart';

enum ExpenseCategory {
  headquarters,
  exHeadquarters,
  outstation,
  travel,
  other,
}

enum ExpenseStatus { pending, approved, rejected }

enum OtherExpenseSubcategory { mobile, internet, stationery, other }

extension ExpenseCategoryX on ExpenseCategory {
  String get id {
    switch (this) {
      case ExpenseCategory.headquarters:
        return 'hq';
      case ExpenseCategory.exHeadquarters:
        return 'ex_hq';
      case ExpenseCategory.outstation:
        return 'outstation';
      case ExpenseCategory.travel:
        return 'travel';
      case ExpenseCategory.other:
        return 'other';
    }
  }

  String get title {
    switch (this) {
      case ExpenseCategory.headquarters:
        return 'Headquarters (H.Q.) Allowance';
      case ExpenseCategory.exHeadquarters:
        return 'Ex-H.Q. Allowance';
      case ExpenseCategory.outstation:
        return 'Outstation Allowance';
      case ExpenseCategory.travel:
        return 'Travel Allowance';
      case ExpenseCategory.other:
        return 'Mobile, Internet & Other';
    }
  }

  String get shortTitle {
    switch (this) {
      case ExpenseCategory.headquarters:
        return 'H.Q. Allowance';
      case ExpenseCategory.exHeadquarters:
        return 'Ex-H.Q. Allowance';
      case ExpenseCategory.outstation:
        return 'Outstation';
      case ExpenseCategory.travel:
        return 'Travel Allowance';
      case ExpenseCategory.other:
        return 'Other Expenses';
    }
  }

  String rateLabel(ExpenseRates rates) {
    switch (this) {
      case ExpenseCategory.headquarters:
        return '₹${_money(rates.hqPerDay)} / eligible day';
      case ExpenseCategory.exHeadquarters:
        return '₹${_money(rates.exHqPerDay)} / eligible day · ≥ ${rates.exHqMinOneWayKm.toStringAsFixed(0)} KM';
      case ExpenseCategory.outstation:
        return '₹${_money(rates.outstationPerDay)} / eligible day';
      case ExpenseCategory.travel:
        return '₹${_money(rates.travelPerKm)} / KM';
      case ExpenseCategory.other:
        return 'As per company policy';
    }
  }

  String get subtitle {
    switch (this) {
      case ExpenseCategory.headquarters:
        return 'Local HQ working-day allowance';
      case ExpenseCategory.exHeadquarters:
        return 'One-way travel of 30 KM or more';
      case ExpenseCategory.outstation:
        return 'Requires company approval';
      case ExpenseCategory.travel:
        return 'Approved kilometre reimbursement';
      case ExpenseCategory.other:
        return 'Bills subject to policy & approval';
    }
  }

  IconData get icon {
    switch (this) {
      case ExpenseCategory.headquarters:
        return Icons.apartment_rounded;
      case ExpenseCategory.exHeadquarters:
        return Icons.directions_car_filled_rounded;
      case ExpenseCategory.outstation:
        return Icons.flight_takeoff_rounded;
      case ExpenseCategory.travel:
        return Icons.route_rounded;
      case ExpenseCategory.other:
        return Icons.receipt_long_rounded;
    }
  }

  Color get accent {
    switch (this) {
      case ExpenseCategory.headquarters:
        return const Color(0xFF2E7D32);
      case ExpenseCategory.exHeadquarters:
        return const Color(0xFF1565C0);
      case ExpenseCategory.outstation:
        return const Color(0xFF6A1B9A);
      case ExpenseCategory.travel:
        return const Color(0xFFEF6C00);
      case ExpenseCategory.other:
        return const Color(0xFF00838F);
    }
  }

  bool get requiresCompanyApproval {
    switch (this) {
      case ExpenseCategory.outstation:
      case ExpenseCategory.other:
      case ExpenseCategory.travel:
        return true;
      case ExpenseCategory.headquarters:
      case ExpenseCategory.exHeadquarters:
        return true;
    }
  }

  static ExpenseCategory? fromId(String? id) {
    final key = (id ?? '').trim().toLowerCase();
    if (key.isEmpty) return null;
    switch (key) {
      case 'food':
      case 'hq':
      case 'headquarters':
        return ExpenseCategory.headquarters;
      case 'fuel':
      case 'ex_hq':
      case 'ex-hq':
      case 'exheadquarters':
        return ExpenseCategory.exHeadquarters;
      case 'travel':
      case 'outstation':
        return ExpenseCategory.outstation;
      case 'phone':
      case 'travel_allowance':
        return ExpenseCategory.travel;
      case 'other':
        return ExpenseCategory.other;
    }
    for (final value in ExpenseCategory.values) {
      if (value.id == key) return value;
    }
    return null;
  }
}

extension ExpenseStatusX on ExpenseStatus {
  String get label {
    switch (this) {
      case ExpenseStatus.pending:
        return 'Pending';
      case ExpenseStatus.approved:
        return 'Approved';
      case ExpenseStatus.rejected:
        return 'Rejected';
    }
  }

  Color get color {
    switch (this) {
      case ExpenseStatus.pending:
        return const Color(0xFFF9A825);
      case ExpenseStatus.approved:
        return AppColors.primary;
      case ExpenseStatus.rejected:
        return const Color(0xFFC62828);
    }
  }

  IconData get icon {
    switch (this) {
      case ExpenseStatus.pending:
        return Icons.hourglass_top_rounded;
      case ExpenseStatus.approved:
        return Icons.check_circle_rounded;
      case ExpenseStatus.rejected:
        return Icons.cancel_rounded;
    }
  }
}

extension OtherExpenseSubcategoryX on OtherExpenseSubcategory {
  String get label {
    switch (this) {
      case OtherExpenseSubcategory.mobile:
        return 'Mobile';
      case OtherExpenseSubcategory.internet:
        return 'Internet';
      case OtherExpenseSubcategory.stationery:
        return 'Stationery';
      case OtherExpenseSubcategory.other:
        return 'Other Expenses';
    }
  }
}

class ExpenseAttachment {
  const ExpenseAttachment({required this.path, required this.name});

  final String path;
  final String name;
}

class ExpenseEntry {
  const ExpenseEntry({
    required this.id,
    required this.category,
    required this.expenseDate,
    required this.description,
    required this.claimedAmount,
    required this.approvedAmount,
    required this.payableAmount,
    required this.status,
    required this.submittedAt,
    this.eligibleDays,
    this.travelLocation,
    this.oneWayDistanceKm,
    this.destination,
    this.travelStart,
    this.travelEnd,
    this.startLocation,
    this.endLocation,
    this.approvedKm,
    this.otherSubcategory,
    this.attachment,
    this.rejectionReason,
    this.policyNote,
  });

  final String id;
  final ExpenseCategory category;
  final DateTime expenseDate;
  final String description;
  final double claimedAmount;
  final double approvedAmount;
  final double payableAmount;
  final ExpenseStatus status;
  final DateTime submittedAt;
  final int? eligibleDays;
  final String? travelLocation;
  final double? oneWayDistanceKm;
  final String? destination;
  final DateTime? travelStart;
  final DateTime? travelEnd;
  final String? startLocation;
  final String? endLocation;
  final double? approvedKm;
  final OtherExpenseSubcategory? otherSubcategory;
  final ExpenseAttachment? attachment;
  final String? rejectionReason;
  final String? policyNote;

  ExpenseEntry copyWith({
    ExpenseStatus? status,
    double? approvedAmount,
    double? payableAmount,
    String? rejectionReason,
  }) {
    return ExpenseEntry(
      id: id,
      category: category,
      expenseDate: expenseDate,
      description: description,
      claimedAmount: claimedAmount,
      approvedAmount: approvedAmount ?? this.approvedAmount,
      payableAmount: payableAmount ?? this.payableAmount,
      status: status ?? this.status,
      submittedAt: submittedAt,
      eligibleDays: eligibleDays,
      travelLocation: travelLocation,
      oneWayDistanceKm: oneWayDistanceKm,
      destination: destination,
      travelStart: travelStart,
      travelEnd: travelEnd,
      startLocation: startLocation,
      endLocation: endLocation,
      approvedKm: approvedKm,
      otherSubcategory: otherSubcategory,
      attachment: attachment,
      rejectionReason: rejectionReason ?? this.rejectionReason,
      policyNote: policyNote,
    );
  }
}

class ExpenseTotals {
  const ExpenseTotals({
    required this.claimed,
    required this.approved,
    required this.pending,
  });

  final double claimed;
  final double approved;
  final double pending;
}

String _money(double value) {
  if (value == value.roundToDouble()) {
    return value.toStringAsFixed(0);
  }
  return value.toStringAsFixed(2);
}
