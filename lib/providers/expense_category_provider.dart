import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../models/expense_category.dart';

class ExpenseCategoryProvider extends ChangeNotifier {
  static final Uri _uri = Uri.parse(
    'https://slhomeopharma.com/api/app/expense-categories',
  );

  List<ExpenseCategoryOption> categories = const [];
  ExpenseCategoryMeta meta = const ExpenseCategoryMeta(
    maxAmount: null,
    maxAgeDays: null,
  );
  bool loading = false;
  String? errorMessage;

  void clear() {
    categories = const [];
    meta = const ExpenseCategoryMeta(maxAmount: null, maxAgeDays: null);
    loading = false;
    errorMessage = null;
    notifyListeners();
  }

  ExpenseCategoryOption? byCode(String? code) {
    if (code == null || code.isEmpty) return null;
    for (final item in categories) {
      if (item.code == code) return item;
    }
    return null;
  }

  Future<void> fetch({
    required String token,
    String tokenType = 'Bearer',
  }) async {
    loading = true;
    errorMessage = null;
    notifyListeners();

    try {
      debugPrint('EXPENSE CATEGORIES GET $_uri');
      final response = await http
          .get(_uri, headers: _headers(token, tokenType))
          .timeout(const Duration(seconds: 30));
      debugPrint('EXPENSE CATEGORIES status ${response.statusCode}');
      debugPrint('EXPENSE CATEGORIES response ${response.body}');
      final body = _decode(response.body);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        errorMessage = _message(body, 'Could not load expense categories.');
        return;
      }
      final result = ExpenseCategoryResult.fromJson(body);
      categories = result.categories;
      meta = result.meta;
      if (categories.isEmpty) {
        errorMessage = 'No expense categories available.';
      }
    } on TimeoutException {
      errorMessage = 'Request timed out. Please check your connection.';
    } on SocketException {
      errorMessage = 'Unable to connect. Please check your internet.';
    } on http.ClientException {
      errorMessage = 'Unable to connect. Please try again.';
    } on FormatException catch (error) {
      errorMessage = error.message;
    } catch (error) {
      errorMessage = error.toString();
    } finally {
      loading = false;
      notifyListeners();
    }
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

  String _message(Map<String, dynamic> body, String fallback) {
    final message = body['message'];
    if (message is String && message.trim().isNotEmpty) return message.trim();
    return fallback;
  }
}
