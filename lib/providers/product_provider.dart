import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../models/product.dart';

class ProductProvider extends ChangeNotifier {
  static const String _path = 'https://slhomeopharma.com/api/app/products';
  static const int _perPage = 50;

  List<Product> products = const [];
  List<String> categories = const [];
  int total = 0;
  bool loading = false;
  bool loadingMore = false;
  bool hasMore = false;
  String? errorMessage;
  String _search = '';
  String _category = '';
  bool _inStockOnly = false;
  int _page = 1;
  int _ticket = 0;

  String get search => _search;
  String get category => _category;
  bool get inStockOnly => _inStockOnly;

  void clear() {
    _ticket++;
    products = const [];
    categories = const [];
    total = 0;
    loading = false;
    loadingMore = false;
    hasMore = false;
    errorMessage = null;
    _search = '';
    _category = '';
    _inStockOnly = false;
    _page = 1;
    notifyListeners();
  }

  /// Loads the first page for the given filters, replacing the current list.
  Future<void> fetch({
    required String token,
    String tokenType = 'Bearer',
    String search = '',
    String category = '',
    bool inStockOnly = false,
  }) async {
    final ticket = ++_ticket;
    _search = search.trim();
    _category = category;
    _inStockOnly = inStockOnly;
    loading = true;
    loadingMore = false;
    errorMessage = null;
    notifyListeners();

    final result = await _request(token: token, tokenType: tokenType, page: 1);
    if (ticket != _ticket) return;

    final page = result.page;
    if (page != null) {
      products = page.products;
      hasMore = page.hasMore;
      total = page.total;
      _page = page.currentPage;
      if (page.categories.isNotEmpty) categories = page.categories;
    }
    errorMessage = result.error;
    loading = false;
    notifyListeners();
  }

  /// Appends the next page for the current filters, if there is one.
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

    final page = result.page;
    if (page != null) {
      products = [...products, ...page.products];
      hasMore = page.hasMore;
      total = page.total;
      _page = page.currentPage;
    }
    errorMessage = result.error;
    loadingMore = false;
    notifyListeners();
  }

  /// Loads a single product. On success the matching entry in [products] is
  /// replaced too, so the list stays in sync with the latest details.
  Future<ProductDetailFetch> fetchProduct({
    required String token,
    String tokenType = 'Bearer',
    required int id,
  }) async {
    try {
      final response = await http
          .get(Uri.parse('$_path/$id'), headers: _headers(token, tokenType))
          .timeout(const Duration(seconds: 30));

      final body = _decodeResponse(response.body);
      if (response.statusCode == 404) {
        return const ProductDetailFetch.error('This product is not available.');
      }
      if (response.statusCode < 200 || response.statusCode >= 300) {
        return ProductDetailFetch.error(
          body['message'] as String? ?? 'Could not load product details.',
        );
      }
      final data = body['data'];
      if (data is! Map<String, dynamic>) {
        return const ProductDetailFetch.error(
          'Product response is missing data.',
        );
      }

      final product = Product.fromJson(data);
      final index = products.indexOf(product);
      if (index != -1) {
        products = [...products]..[index] = product;
        notifyListeners();
      }
      return ProductDetailFetch.product(product);
    } on TimeoutException {
      return const ProductDetailFetch.error(
        'Request timed out. Please check your connection.',
      );
    } on SocketException {
      return const ProductDetailFetch.error(
        'Unable to connect. Please check your internet.',
      );
    } on http.ClientException {
      return const ProductDetailFetch.error(
        'Unable to connect. Please try again.',
      );
    } on FormatException catch (error) {
      return ProductDetailFetch.error(error.message);
    }
  }

  Future<_ProductFetch> _request({
    required String token,
    required String tokenType,
    required int page,
  }) async {
    final uri = Uri.parse(_path).replace(
      queryParameters: {
        'search': _search,
        'category': _category,
        'in_stock': _inStockOnly ? '1' : '',
        'per_page': '$_perPage',
        'page': '$page',
      },
    );

    try {
      final response = await http
          .get(uri, headers: _headers(token, tokenType))
          .timeout(const Duration(seconds: 30));

      final body = _decodeResponse(response.body);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        return _ProductFetch.error(
          body['message'] as String? ?? 'Could not load products.',
        );
      }
      if (body['data'] is! List) {
        return const _ProductFetch.error('Product response is missing data.');
      }
      return _ProductFetch.page(ProductListResult.fromJson(body));
    } on TimeoutException {
      return const _ProductFetch.error(
        'Request timed out. Please check your connection.',
      );
    } on SocketException {
      return const _ProductFetch.error(
        'Unable to connect. Please check your internet.',
      );
    } on http.ClientException {
      return const _ProductFetch.error('Unable to connect. Please try again.');
    } on FormatException catch (error) {
      return _ProductFetch.error(error.message);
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

  Map<String, dynamic> _decodeResponse(String responseBody) {
    if (responseBody.trim().isEmpty) return <String, dynamic>{};
    final dynamic decoded;
    try {
      decoded = jsonDecode(responseBody);
    } on FormatException {
      throw const FormatException('Server returned an invalid response.');
    }
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Server returned an invalid response.');
    }
    return decoded;
  }
}

class ProductDetailFetch {
  const ProductDetailFetch.product(Product this.product) : error = null;
  const ProductDetailFetch.error(String this.error) : product = null;

  final Product? product;
  final String? error;
}

class _ProductFetch {
  const _ProductFetch.page(ProductListResult this.page) : error = null;
  const _ProductFetch.error(String this.error) : page = null;

  final ProductListResult? page;
  final String? error;
}
