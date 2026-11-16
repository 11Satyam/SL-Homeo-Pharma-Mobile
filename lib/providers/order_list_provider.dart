import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../models/order_record.dart';

class OrderListProvider extends ChangeNotifier {
  static const String _path = 'https://slhomeopharma.com/api/app/orders';
  static const int _perPage = 20;

  List<OrderRecord> items = const [];
  bool loading = false;
  bool loadingMore = false;
  bool hasMore = false;
  String? errorMessage;
  int total = 0;
  int _page = 1;
  int _ticket = 0;

  String status = '';
  String search = '';
  int? shopId;
  DateTime? from;
  DateTime? to;

  OrderRecord? byId(int id) {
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
    search = '';
    shopId = null;
    from = null;
    to = null;
    notifyListeners();
  }

  Future<void> fetch({
    required String token,
    String tokenType = 'Bearer',
    String? status,
    String? search,
    int? shopId,
    DateTime? from,
    DateTime? to,
    bool clearStatus = false,
    bool clearSearch = false,
    bool clearShop = false,
    bool clearDates = false,
  }) async {
    final ticket = ++_ticket;
    if (clearStatus) {
      this.status = '';
    } else if (status != null) {
      this.status = status;
    }
    if (clearSearch) {
      this.search = '';
    } else if (search != null) {
      this.search = search.trim();
    }
    if (clearShop) {
      this.shopId = null;
    } else if (shopId != null) {
      this.shopId = shopId;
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

  Future<_OrderListFetch> _request({
    required String token,
    required String tokenType,
    required int page,
  }) async {
    final uri = Uri.parse(_path).replace(
      queryParameters: {
        'status': status,
        'shop_id': shopId?.toString() ?? '',
        'search': search,
        'from': from == null ? '' : _date(from!),
        'to': to == null ? '' : _date(to!),
        'per_page': '$_perPage',
        'page': '$page',
      },
    );

    try {
      debugPrint('ORDERS GET $uri');
      final response = await http
          .get(uri, headers: _headers(token, tokenType))
          .timeout(const Duration(seconds: 30));
      debugPrint('ORDERS status ${response.statusCode}');
      debugPrint('ORDERS response ${response.body}');
      final body = _decode(response.body);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        return _OrderListFetch.error(
          _message(body, 'Could not load orders.'),
        );
      }
      if (body['data'] is! List) {
        return const _OrderListFetch.error('Order response is missing data.');
      }
      return _OrderListFetch.page(OrderListResult.fromJson(body));
    } on TimeoutException {
      return const _OrderListFetch.error(
        'Request timed out. Please check your connection.',
      );
    } on SocketException {
      return const _OrderListFetch.error(
        'Unable to connect. Please check your internet.',
      );
    } on http.ClientException {
      return const _OrderListFetch.error(
        'Unable to connect. Please try again.',
      );
    } on FormatException catch (error) {
      return _OrderListFetch.error(error.message);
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

class _OrderListFetch {
  const _OrderListFetch.page(OrderListResult this.page) : error = null;
  const _OrderListFetch.error(String this.error) : page = null;

  final OrderListResult? page;
  final String? error;
}
