import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class ExpenseSubmitResult {
  const ExpenseSubmitResult.success({
    this.message = 'Expense submitted.',
    this.amount,
    this.categoryCode,
  }) : success = true;

  const ExpenseSubmitResult.failure(this.message)
    : success = false,
      amount = null,
      categoryCode = null;

  final bool success;
  final String? message;
  final double? amount;
  final String? categoryCode;
}

class ExpenseProvider extends ChangeNotifier {
  static final Uri _uri = Uri.parse(
    'https://slhomeopharma.com/api/app/expenses',
  );

  bool submitting = false;

  void clear() {
    submitting = false;
    notifyListeners();
  }

  Future<ExpenseSubmitResult> submit({
    required String token,
    String tokenType = 'Bearer',
    required String categoryCode,
    required double amount,
    required DateTime expenseDate,
    required String description,
  }) async {
    final code = categoryCode.trim();
    final trimmed = description.trim();
    if (code.isEmpty) {
      return const ExpenseSubmitResult.failure('Please select a category.');
    }
    if (amount <= 0) {
      return const ExpenseSubmitResult.failure(
        'Claimed amount must be greater than zero.',
      );
    }

    final payload = {
      'category': code,
      'amount': amount.toStringAsFixed(2),
      'expense_date':
          '${expenseDate.year.toString().padLeft(4, '0')}-'
          '${expenseDate.month.toString().padLeft(2, '0')}-'
          '${expenseDate.day.toString().padLeft(2, '0')}',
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
      return ExpenseSubmitResult.success(
        message: _text(body['message']) ?? 'Expense submitted.',
        amount: amount,
        categoryCode: code,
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
}
