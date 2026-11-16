import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../core/expense_rates.dart';
import '../models/expense.dart';

class ExpenseSubmitResult {
  const ExpenseSubmitResult.success(this.entry, [this.message])
    : success = true;
  const ExpenseSubmitResult.failure(this.message)
    : success = false,
      entry = null;

  final bool success;
  final ExpenseEntry? entry;
  final String? message;
}

class ExpenseProvider extends ChangeNotifier {
  ExpenseProvider({ExpenseRates rates = ExpenseRates.company}) : _rates = rates;

  static final Uri _uri = Uri.parse(
    'https://slhomeopharma.com/api/app/expenses',
  );

  final ExpenseRates _rates;
  final List<ExpenseEntry> _items = [];

  bool submitting = false;
  ExpenseCategory? filterCategory;
  ExpenseStatus? filterStatus;
  DateTime? filterFrom;
  DateTime? filterTo;

  ExpenseRates get rates => _rates;
  List<ExpenseEntry> get all => List.unmodifiable(_items);

  List<ExpenseEntry> get filtered {
    return _items.where((item) {
      if (filterCategory != null && item.category != filterCategory) {
        return false;
      }
      if (filterStatus != null && item.status != filterStatus) return false;
      if (filterFrom != null) {
        final day = DateTime(
          item.expenseDate.year,
          item.expenseDate.month,
          item.expenseDate.day,
        );
        final from = DateTime(
          filterFrom!.year,
          filterFrom!.month,
          filterFrom!.day,
        );
        if (day.isBefore(from)) return false;
      }
      if (filterTo != null) {
        final day = DateTime(
          item.expenseDate.year,
          item.expenseDate.month,
          item.expenseDate.day,
        );
        final to = DateTime(filterTo!.year, filterTo!.month, filterTo!.day);
        if (day.isAfter(to)) return false;
      }
      return true;
    }).toList()
      ..sort((a, b) => b.submittedAt.compareTo(a.submittedAt));
  }

  ExpenseTotals get totals {
    var claimed = 0.0;
    var approved = 0.0;
    var pending = 0.0;
    for (final item in _items) {
      claimed += item.claimedAmount;
      if (item.status == ExpenseStatus.approved) {
        approved += item.approvedAmount;
      } else if (item.status == ExpenseStatus.pending) {
        pending += item.claimedAmount;
      }
    }
    return ExpenseTotals(
      claimed: claimed,
      approved: approved,
      pending: pending,
    );
  }

  ExpenseEntry? byId(String id) {
    for (final item in _items) {
      if (item.id == id) return item;
    }
    return null;
  }

  void setFilters({
    ExpenseCategory? category,
    ExpenseStatus? status,
    DateTime? from,
    DateTime? to,
    bool clearCategory = false,
    bool clearStatus = false,
    bool clearDates = false,
  }) {
    if (clearCategory) {
      filterCategory = null;
    } else if (category != null) {
      filterCategory = category;
    }
    if (clearStatus) {
      filterStatus = null;
    } else if (status != null) {
      filterStatus = status;
    }
    if (clearDates) {
      filterFrom = null;
      filterTo = null;
    } else {
      if (from != null) filterFrom = from;
      if (to != null) filterTo = to;
    }
    notifyListeners();
  }

  void clearFilters() {
    filterCategory = null;
    filterStatus = null;
    filterFrom = null;
    filterTo = null;
    notifyListeners();
  }

  void clear() {
    _items.clear();
    filterCategory = null;
    filterStatus = null;
    filterFrom = null;
    filterTo = null;
    submitting = false;
    notifyListeners();
  }

  double calculateClaimed({
    required ExpenseCategory category,
    int eligibleDays = 0,
    double approvedKm = 0,
    double claimedAmount = 0,
  }) {
    switch (category) {
      case ExpenseCategory.headquarters:
        return _rates.hqAllowance(eligibleDays);
      case ExpenseCategory.exHeadquarters:
        return _rates.exHqAllowance(eligibleDays);
      case ExpenseCategory.outstation:
        return _rates.outstationAllowance(eligibleDays);
      case ExpenseCategory.travel:
        return _rates.travelAllowance(approvedKm);
      case ExpenseCategory.other:
        return claimedAmount < 0 ? 0 : claimedAmount;
    }
  }

  Future<ExpenseSubmitResult> submit({
    required String token,
    String tokenType = 'Bearer',
    required ExpenseCategory category,
    required DateTime expenseDate,
    required String description,
    int? eligibleDays,
    String? travelLocation,
    double? oneWayDistanceKm,
    String? destination,
    DateTime? travelStart,
    DateTime? travelEnd,
    String? startLocation,
    String? endLocation,
    double? approvedKm,
    OtherExpenseSubcategory? otherSubcategory,
    double? manualClaimedAmount,
    ExpenseAttachment? attachment,
  }) async {
    final trimmed = description.trim();
    if (trimmed.isEmpty) {
      return const ExpenseSubmitResult.failure('Please enter a description.');
    }

    final validationError = _validate(
      category: category,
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
      manualClaimedAmount: manualClaimedAmount,
      attachment: attachment,
    );
    if (validationError != null) {
      return ExpenseSubmitResult.failure(validationError);
    }

    final claimed = calculateClaimed(
      category: category,
      eligibleDays: eligibleDays ?? 0,
      approvedKm: approvedKm ?? 0,
      claimedAmount: manualClaimedAmount ?? 0,
    );
    if (claimed <= 0) {
      return const ExpenseSubmitResult.failure(
        'Claimed amount must be greater than zero.',
      );
    }

    final amount = claimed.toStringAsFixed(2);
    final date =
        '${expenseDate.year.toString().padLeft(4, '0')}-'
        '${expenseDate.month.toString().padLeft(2, '0')}-'
        '${expenseDate.day.toString().padLeft(2, '0')}';
    final payload = {
      'category': category.id,
      'amount': amount,
      'expense_date': date,
      'description': trimmed,
    };

    submitting = true;
    notifyListeners();
    try {
      final idempotencyKey = _idempotencyKey();
      final headers = _headers(token, tokenType)
        ..['Idempotency-Key'] = idempotencyKey;
      debugPrint('EXPENSE POST $_uri');
      debugPrint('EXPENSE header Idempotency-Key $idempotencyKey');
      debugPrint('EXPENSE body $payload');
      final response = await http
          .post(
            _uri,
            headers: headers,
            body: jsonEncode(payload),
          )
          .timeout(const Duration(seconds: 30));
      debugPrint('EXPENSE status ${response.statusCode}');
      debugPrint('EXPENSE response ${response.body}');
      final body = _decode(response.body);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        final error = _message(body, 'Could not submit the expense.');
        debugPrint('EXPENSE error $error');
        return ExpenseSubmitResult.failure(error);
      }

      final serverId = _serverId(body);
      final entry = ExpenseEntry(
        id: serverId ?? 'EXP-${DateTime.now().millisecondsSinceEpoch}',
        category: category,
        expenseDate: expenseDate,
        description: trimmed,
        claimedAmount: double.parse(amount),
        approvedAmount: 0,
        payableAmount: 0,
        status: ExpenseStatus.pending,
        submittedAt: DateTime.now(),
        eligibleDays: eligibleDays,
        travelLocation: travelLocation?.trim(),
        oneWayDistanceKm: oneWayDistanceKm,
        destination: destination?.trim(),
        travelStart: travelStart,
        travelEnd: travelEnd,
        startLocation: startLocation?.trim(),
        endLocation: endLocation?.trim(),
        approvedKm: approvedKm,
        otherSubcategory: otherSubcategory,
        attachment: attachment,
        policyNote: _policyNote(category),
      );
      _items.insert(0, entry);
      notifyListeners();
      return ExpenseSubmitResult.success(
        entry,
        _text(body['message']) ?? 'Expense submitted.',
      );
    } on TimeoutException catch (error) {
      debugPrint('EXPENSE error $error');
      return const ExpenseSubmitResult.failure(
        'Request timed out. Please check your connection.',
      );
    } on SocketException catch (error) {
      debugPrint('EXPENSE error $error');
      return const ExpenseSubmitResult.failure(
        'Unable to connect. Please check your internet.',
      );
    } on http.ClientException catch (error) {
      debugPrint('EXPENSE error $error');
      return const ExpenseSubmitResult.failure(
        'Unable to connect. Please try again.',
      );
    } on FormatException catch (error) {
      debugPrint('EXPENSE error $error');
      return ExpenseSubmitResult.failure(error.message);
    } catch (error) {
      debugPrint('EXPENSE error $error');
      return ExpenseSubmitResult.failure(error.toString());
    } finally {
      submitting = false;
      notifyListeners();
    }
  }

  String? _validate({
    required ExpenseCategory category,
    int? eligibleDays,
    String? travelLocation,
    double? oneWayDistanceKm,
    String? destination,
    DateTime? travelStart,
    DateTime? travelEnd,
    String? startLocation,
    String? endLocation,
    double? approvedKm,
    OtherExpenseSubcategory? otherSubcategory,
    double? manualClaimedAmount,
    ExpenseAttachment? attachment,
  }) {
    switch (category) {
      case ExpenseCategory.headquarters:
        if (eligibleDays == null || eligibleDays < 1) {
          return 'Enter eligible working days (at least 1).';
        }
      case ExpenseCategory.exHeadquarters:
        if (travelLocation == null || travelLocation.trim().isEmpty) {
          return 'Enter the travel location.';
        }
        if (oneWayDistanceKm == null || oneWayDistanceKm <= 0) {
          return 'Enter a valid one-way distance.';
        }
        if (!_rates.isExHqEligible(oneWayDistanceKm)) {
          return 'Ex-H.Q. requires one-way distance of '
              '${_rates.exHqMinOneWayKm.toStringAsFixed(0)} KM or more.';
        }
        if (eligibleDays == null || eligibleDays < 1) {
          return 'Enter eligible working days (at least 1).';
        }
      case ExpenseCategory.outstation:
        if (destination == null || destination.trim().isEmpty) {
          return 'Enter the destination.';
        }
        if (travelStart == null || travelEnd == null) {
          return 'Select travel start and end dates.';
        }
        if (travelEnd.isBefore(travelStart)) {
          return 'Travel end date cannot be before start date.';
        }
        if (eligibleDays == null || eligibleDays < 1) {
          return 'Enter eligible days (at least 1).';
        }
      case ExpenseCategory.travel:
        if (startLocation == null || startLocation.trim().isEmpty) {
          return 'Enter the starting location.';
        }
        if (endLocation == null || endLocation.trim().isEmpty) {
          return 'Enter the destination.';
        }
        if (approvedKm == null || approvedKm <= 0) {
          return 'Enter total approved kilometres.';
        }
        if (attachment == null) {
          return 'Attach a supporting travel document or bill.';
        }
      case ExpenseCategory.other:
        if (otherSubcategory == null) {
          return 'Select an expense subcategory.';
        }
        if (manualClaimedAmount == null || manualClaimedAmount <= 0) {
          return 'Enter a valid claimed amount.';
        }
        if (attachment == null) {
          return 'Upload a bill or receipt for this expense.';
        }
    }
    return null;
  }

  String _policyNote(ExpenseCategory category) {
    switch (category) {
      case ExpenseCategory.headquarters:
        return 'Claimed under H.Q. allowance policy. Final payment after company review.';
      case ExpenseCategory.exHeadquarters:
        return 'Eligible only when one-way distance is '
            '${_rates.exHqMinOneWayKm.toStringAsFixed(0)} KM or more.';
      case ExpenseCategory.outstation:
        return 'Outstation claims require company approval before payment.';
      case ExpenseCategory.travel:
        return 'Payable only for approved kilometres with supporting documents.';
      case ExpenseCategory.other:
        return 'Subject to company policy and approved bills.';
    }
  }

  String _idempotencyKey() {
    const alphabet =
        'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_';
    final random = Random.secure();
    return List.generate(
      24,
      (_) => alphabet[random.nextInt(alphabet.length)],
    ).join();
  }

  Map<String, String> _headers(String token, String tokenType) {
    final type = tokenType.trim().isEmpty ? 'Bearer' : tokenType.trim();
    return {
      'Accept': 'application/json',
      'Content-Type': 'application/json',
      'Authorization': '$type $token',
    };
  }

  Map<String, dynamic> _decode(String responseBody) {
    if (responseBody.trim().isEmpty) return <String, dynamic>{};
    final decoded = jsonDecode(responseBody);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Server returned an invalid response.');
    }
    return decoded;
  }

  String? _text(dynamic value) {
    if (value is String) {
      final text = value.trim();
      return text.isEmpty ? null : text;
    }
    if (value is List && value.isNotEmpty) {
      return value.first.toString().trim();
    }
    return null;
  }

  String _message(Map<String, dynamic> body, String fallback) {
    final errors = body['errors'];
    if (errors is Map) {
      final lines = <String>[];
      for (final value in errors.values) {
        if (value is List) {
          lines.addAll(
            value
                .map((item) => item.toString().trim())
                .where((item) => item.isNotEmpty),
          );
        }
      }
      if (lines.isNotEmpty) return lines.join('\n');
    }
    return _text(body['message']) ?? fallback;
  }

  String? _serverId(Map<String, dynamic> body) {
    final data = body['data'];
    if (data is Map) {
      final id = data['id'];
      if (id != null) return id.toString();
    }
    final id = body['id'];
    if (id != null) return id.toString();
    return null;
  }
}
