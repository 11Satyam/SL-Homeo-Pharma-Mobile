import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../models/expense_record.dart';

class ExpenseHistoryProvider extends ChangeNotifier {
  static const String _path = 'https://slhomeopharma.com/api/app/expenses';
  static const int _perPage = 20;

  List<ExpenseRecord> items = const [];
  bool loading = false;
  bool loadingMore = false;
  bool hasMore = false;
  String? errorMessage;
  int total = 0;
  int _page = 1;
  int _ticket = 0;

  String status = '';
  DateTime? from;
  DateTime? to;

  double get claimedTotal =>
      items.fold<double>(0, (sum, item) => sum + item.amount);

  double get approvedTotal => items
      .where((item) => item.status == ExpenseRecordStatus.approved)
      .fold<double>(0, (sum, item) => sum + item.amount);

  double get pendingTotal => items
      .where((item) => item.status == ExpenseRecordStatus.submitted)
      .fold<double>(0, (sum, item) => sum + item.amount);

  ExpenseRecord? byId(int id) {
    for (final item in items) {
      if (item.id == id) return item;
    }
    return null;
  }

  void clear() {
    _ticket++;
    items = const [];
    loading = false;
    loadingMore = false;
    hasMore = false;
    errorMessage = null;
    total = 0;
    _page = 1;
    status = '';
    from = null;
    to = null;
    notifyListeners();
  }

  Future<void> fetch({
    required String token,
    String tokenType = 'Bearer',
    String? status,
    DateTime? from,
    DateTime? to,
    bool clearStatus = false,
    bool clearDates = false,
  }) async {
    final ticket = ++_ticket;
    if (clearStatus) {
      this.status = '';
    } else if (status != null) {
      this.status = status;
    }
    if (clearDates) {
      this.from = null;
      this.to = null;
    } else {
      if (from != null) this.from = from;
      if (to != null) this.to = to;
    }

    loading = true;
    loadingMore = false;
    errorMessage = null;
    notifyListeners();

    final result = await _request(token: token, tokenType: tokenType, page: 1);
    if (ticket != _ticket) return;

    if (result.page != null) {
      items = result.page!.items;
      hasMore = result.page!.hasMore;
      total = result.page!.total;
      _page = result.page!.currentPage;
      errorMessage = null;
    } else {
      errorMessage = result.error;
    }
    loading = false;
    notifyListeners();
  }

  Future<void> loadMore({
    required String token,
    String tokenType = 'Bearer',
  }) async {
    if (loading || loadingMore || !hasMore) return;
    final ticket = _ticket;
    loadingMore = true;
    notifyListeners();

    final result = await _request(
      token: token,
      tokenType: tokenType,
      page: _page + 1,
    );
    if (ticket != _ticket) return;

    if (result.page != null) {
      items = [...items, ...result.page!.items];
      hasMore = result.page!.hasMore;
      total = result.page!.total;
      _page = result.page!.currentPage;
    } else {
      errorMessage = result.error;
    }
    loadingMore = false;
    notifyListeners();
  }

  Future<void> clearFilters({
    required String token,
    String tokenType = 'Bearer',
  }) {
    return fetch(
      token: token,
      tokenType: tokenType,
      clearStatus: true,
      clearDates: true,
    );
  }

  Future<_ExpenseHistoryFetch> _request({
    required String token,
    required String tokenType,
    required int page,
  }) async {
    final uri = Uri.parse(_path).replace(
      queryParameters: {
        'status': status,
        'from': from == null ? '' : _date(from!),
        'to': to == null ? '' : _date(to!),
        'per_page': '$_perPage',
        'page': '$page',
      },
    );

    try {
      debugPrint('EXPENSE HISTORY GET $uri');
      final response = await http
          .get(uri, headers: _headers(token, tokenType))
          .timeout(const Duration(seconds: 30));
      debugPrint('EXPENSE HISTORY status ${response.statusCode}');
      debugPrint('EXPENSE HISTORY response ${response.body}');
      final body = _decode(response.body);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        return _ExpenseHistoryFetch.error(
          _message(body, 'Could not load expenses.'),
        );
      }
      if (body['data'] is! List) {
        return const _ExpenseHistoryFetch.error(
          'Expense response is missing data.',
        );
      }
      return _ExpenseHistoryFetch.page(ExpenseRecordListResult.fromJson(body));
    } on TimeoutException {
      return const _ExpenseHistoryFetch.error(
        'Request timed out. Please check your connection.',
      );
    } on SocketException {
      return const _ExpenseHistoryFetch.error(
        'Unable to connect. Please check your internet.',
      );
    } on http.ClientException {
      return const _ExpenseHistoryFetch.error(
        'Unable to connect. Please try again.',
      );
    } on FormatException catch (error) {
      return _ExpenseHistoryFetch.error(error.message);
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

  String _date(DateTime value) {
    final local = DateTime(value.year, value.month, value.day);
    return '${local.year.toString().padLeft(4, '0')}-'
        '${local.month.toString().padLeft(2, '0')}-'
        '${local.day.toString().padLeft(2, '0')}';
  }
}

class _ExpenseHistoryFetch {
  const _ExpenseHistoryFetch.page(ExpenseRecordListResult this.page)
    : error = null;
  const _ExpenseHistoryFetch.error(String this.error) : page = null;

  final ExpenseRecordListResult? page;
  final String? error;
}
