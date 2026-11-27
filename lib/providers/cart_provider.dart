import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../core/discount.dart';
import '../models/cart.dart';

class CartAddResult {
  const CartAddResult.success([this.message = 'Added to order.'])
    : success = true;
  const CartAddResult.failure(this.message) : success = false;

  final bool success;
  final String message;
}

class CheckoutResult {
  const CheckoutResult.success({
    this.message = 'Order placed successfully.',
    this.orderLabel,
  }) : success = true;

  const CheckoutResult.failure(this.message)
    : success = false,
      orderLabel = null;

  final bool success;
  final String message;
  final String? orderLabel;
}

class CartProvider extends ChangeNotifier {
  static final Uri _cartUri = Uri.parse('https://slhomeopharma.com/api/app/cart');
  static final Uri _itemsUri = Uri.parse(
    'https://slhomeopharma.com/api/app/cart/items',
  );
  static final Uri _checkoutUri = Uri.parse(
    'https://slhomeopharma.com/api/app/cart/checkout',
  );

  ShopCart? cart;
  int? shopId;
  bool loading = false;
  bool clearing = false;
  bool submitting = false;
  int? removingProductId;
  int? updatingProductId;
  String? errorMessage;
  int _ticket = 0;
  final Map<int, Map<int, double>> _discounts = {};
  final Map<int, String> _images = {};

  void clearAll() {
    _ticket++;
    cart = null;
    shopId = null;
    loading = false;
    clearing = false;
    submitting = false;
    removingProductId = null;
    updatingProductId = null;
    errorMessage = null;
    _discounts.clear();
    _images.clear();
    notifyListeners();
  }

  double discountPercent(int shopId, int productId) =>
      _discounts[shopId]?[productId] ?? 0;

  void setLineDiscount({
    required int shopId,
    required int productId,
    required double percent,
  }) {
    final safe = percent.clamp(0, 100).toDouble();
    _discounts.putIfAbsent(shopId, () => {})[productId] = safe;
    final current = cart;
    if (current != null && this.shopId == shopId) {
      cart = current.copyWith(
        items: [
          for (final line in current.items)
            if (line.productId == productId)
              line.copyWith(discountPercent: safe)
            else
              line,
        ],
      );
    }
    notifyListeners();
  }

  CartLine? _line(int shopId, int productId) {
    final current = cart;
    if (current == null || this.shopId != shopId) return null;
    for (final line in current.items) {
      if (line.productId == productId) return line;
    }
    return null;
  }

  ShopCart _withStoredDiscounts(ShopCart loaded) {
    final saved = _discounts.putIfAbsent(loaded.shop.id, () => {});
    final items = [
      for (final line in loaded.items)
        _overlayLine(line, saved),
    ];
    return loaded.copyWith(items: items);
  }

  CartLine _overlayLine(CartLine line, Map<int, double> saved) {
    final percent = line.discountPercent > 0
        ? line.discountPercent
        : (saved[line.productId] ?? 0);
    if (percent > 0) saved[line.productId] = percent;
    final image = line.imageUrl ?? _images[line.productId];
    if (percent == line.discountPercent && image == line.imageUrl) return line;
    return line.copyWith(discountPercent: percent, imageUrl: image);
  }

  Future<void> load({
    required String token,
    String tokenType = 'Bearer',
    required int shopId,
  }) async {
    final ticket = ++_ticket;
    final switchingShop = this.shopId != shopId;
    this.shopId = shopId;
    if (switchingShop) cart = null;
    loading = true;
    errorMessage = null;
    notifyListeners();

    try {
      final response = await http
          .get(
            _cartUri.replace(queryParameters: {'shop_id': '$shopId'}),
            headers: _headers(token, tokenType),
          )
          .timeout(const Duration(seconds: 30));
      if (ticket != _ticket) return;

      final body = _decodeResponse(response.body);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        errorMessage =
            body['message'] as String? ?? 'Could not load the order.';
        return;
      }
      if (body['data'] is! Map<String, dynamic>) {
        errorMessage = 'Order response is missing data.';
        return;
      }
      cart = _withStoredDiscounts(ShopCart.fromJson(body));
    } on TimeoutException {
      if (ticket != _ticket) return;
      errorMessage = 'Request timed out. Please check your connection.';
    } on SocketException {
      if (ticket != _ticket) return;
      errorMessage = 'Unable to connect. Please check your internet.';
    } on http.ClientException {
      if (ticket != _ticket) return;
      errorMessage = 'Unable to connect. Please try again.';
    } on FormatException catch (error) {
      if (ticket != _ticket) return;
      errorMessage = error.message;
    } finally {
      if (ticket == _ticket) {
        loading = false;
        notifyListeners();
      }
    }
  }

  Future<CartAddResult> addItem({
    required String token,
    String tokenType = 'Bearer',
    required int shopId,
    required int productId,
    required int qty,
    double discountPercent = 0,
    double? unitPrice,
    double? taxRate,
    String? imageUrl,
  }) async {
    final safePercent = discountPercent.clamp(0, 100).toDouble();
    _discounts.putIfAbsent(shopId, () => {})[productId] = safePercent;
    if (imageUrl != null && imageUrl.trim().isNotEmpty) {
      _images[productId] = imageUrl.trim();
    }
    final existing = _line(shopId, productId);
    if (existing != null) {
      return updateQty(
        token: token,
        tokenType: tokenType,
        shopId: shopId,
        productId: productId,
        qty: existing.qty + qty,
        discountPercent: safePercent,
        unitPrice: unitPrice ?? double.tryParse(existing.price),
        taxRate: taxRate ?? double.tryParse(existing.taxRate),
      );
    }
    try {
      final payload = _itemPayload(
        shopId: shopId,
        productId: productId,
        qty: qty,
        discountPercent: safePercent,
        unitPrice: unitPrice,
        taxRate: taxRate,
      );
      debugPrint('CART ADD POST $_itemsUri');
      debugPrint('CART ADD body $payload');
      final response = await http
          .post(
            _itemsUri,
            headers: _headers(token, tokenType),
            body: jsonEncode(payload),
          )
          .timeout(const Duration(seconds: 30));
      debugPrint('CART ADD status ${response.statusCode}');
      debugPrint('CART ADD response ${response.body}');

      final body = _decodeResponse(response.body);
      final message = body['message'] as String?;
      if (response.statusCode < 200 || response.statusCode >= 300) {
        return CartAddResult.failure(
          message ?? 'Could not add this product to the order.',
        );
      }
      await load(token: token, tokenType: tokenType, shopId: shopId);
      return CartAddResult.success(message ?? 'Added to order.');
    } on TimeoutException {
      return const CartAddResult.failure(
        'Request timed out. Please check your connection.',
      );
    } on SocketException {
      return const CartAddResult.failure(
        'Unable to connect. Please check your internet.',
      );
    } on http.ClientException {
      return const CartAddResult.failure(
        'Unable to connect. Please try again.',
      );
    } on FormatException catch (error) {
      return CartAddResult.failure(error.message);
    }
  }

  Future<CartAddResult> updateQty({
    required String token,
    String tokenType = 'Bearer',
    required int shopId,
    required int productId,
    required int qty,
    double? discountPercent,
    double? unitPrice,
    double? taxRate,
  }) async {
    if (qty < 1) {
      return const CartAddResult.failure('Quantity must be at least 1.');
    }
    final line = _line(shopId, productId);
    final safePercent =
        (discountPercent ?? this.discountPercent(shopId, productId))
            .clamp(0, 100)
            .toDouble();
    _discounts.putIfAbsent(shopId, () => {})[productId] = safePercent;
    updatingProductId = productId;
    notifyListeners();
    try {
      final payload = _itemPayload(
        shopId: shopId,
        productId: productId,
        qty: qty,
        discountPercent: safePercent,
        unitPrice: unitPrice ?? double.tryParse(line?.price ?? ''),
        taxRate: taxRate ?? double.tryParse(line?.taxRate ?? ''),
        includeProductId: false,
      );
      final uri = _itemsUri.replace(path: '${_itemsUri.path}/$productId');
      debugPrint('CART UPDATE PATCH $uri');
      debugPrint('CART UPDATE body $payload');
      final response = await http
          .patch(
            uri,
            headers: _headers(token, tokenType),
            body: jsonEncode(payload),
          )
          .timeout(const Duration(seconds: 30));
      debugPrint('CART UPDATE status ${response.statusCode}');
      debugPrint('CART UPDATE response ${response.body}');
      final body = _decodeResponse(response.body);
      final message = body['message'] as String?;
      if (response.statusCode < 200 || response.statusCode >= 300) {
        return CartAddResult.failure(
          message ?? 'Could not update the quantity.',
        );
      }
      await load(token: token, tokenType: tokenType, shopId: shopId);
      return CartAddResult.success(message ?? 'Quantity updated.');
    } on TimeoutException {
      return const CartAddResult.failure(
        'Request timed out. Please check your connection.',
      );
    } on SocketException {
      return const CartAddResult.failure(
        'Unable to connect. Please check your internet.',
      );
    } on http.ClientException {
      return const CartAddResult.failure(
        'Unable to connect. Please try again.',
      );
    } on FormatException catch (error) {
      return CartAddResult.failure(error.message);
    } finally {
      if (updatingProductId == productId) {
        updatingProductId = null;
        notifyListeners();
      }
    }
  }

  Future<CartAddResult> removeItem({
    required String token,
    String tokenType = 'Bearer',
    required int shopId,
    required int productId,
  }) async {
    removingProductId = productId;
    notifyListeners();
    try {
      final result = await _delete(
        uri: _itemsUri.replace(
          path: '${_itemsUri.path}/$productId',
          queryParameters: {'shop_id': '$shopId'},
        ),
        token: token,
        tokenType: tokenType,
        failureMessage: 'Could not remove this product.',
        successMessage: 'Product removed.',
      );
      if (result.success) {
        _discounts[shopId]?.remove(productId);
        await load(token: token, tokenType: tokenType, shopId: shopId);
      }
      return result;
    } finally {
      if (removingProductId == productId) {
        removingProductId = null;
        notifyListeners();
      }
    }
  }

  Future<CheckoutResult> checkout({
    required String token,
    String tokenType = 'Bearer',
    required int shopId,
    required String remarks,
  }) async {
    if (shopId <= 0) {
      debugPrint('CHECKOUT skipped: shop_id is $shopId');
      return const CheckoutResult.failure('Please select a party first.');
    }
    submitting = true;
    notifyListeners();
    try {
      final payload = jsonEncode(_checkoutPayload(shopId: shopId, remarks: remarks));
      final idempotencyKey = _idempotencyKey();
      debugPrint('CHECKOUT POST $_checkoutUri');
      debugPrint('CHECKOUT header Idempotency-Key $idempotencyKey');
      debugPrint('CHECKOUT body $payload');
      final request = http.Request('POST', _checkoutUri)
        ..followRedirects = false
        ..headers.addAll(_headers(token, tokenType))
        ..headers['Idempotency-Key'] = idempotencyKey
        ..body = payload;
      final streamed = await request.send().timeout(const Duration(seconds: 30));
      final response = await http.Response.fromStream(streamed);
      debugPrint('CHECKOUT status ${response.statusCode}');
      debugPrint('CHECKOUT response ${response.body}');
      final body = _decodeResponse(response.body);
      if (!_checkoutAccepted(response.statusCode, body)) {
        return CheckoutResult.failure(
          _failureMessage(body, 'Could not submit the order.'),
        );
      }
      final placed = CheckoutResult.success(
        message: _text(body['message']) ?? 'Order placed successfully.',
        orderLabel: _orderLabel(body),
      );
      // Drop any in-flight cart load so it cannot put the submitted lines back.
      _ticket++;
      _discounts.remove(shopId);
      _clearLocalCart(shopId);
      notifyListeners();
      await _delete(
        uri: _cartUri.replace(queryParameters: {'shop_id': '$shopId'}),
        token: token,
        tokenType: tokenType,
        failureMessage: 'Could not clear the order.',
        successMessage: 'Order cleared.',
      );
      _clearLocalCart(shopId);
      return placed;
    } on TimeoutException catch (error) {
      debugPrint('CHECKOUT error $error');
      return const CheckoutResult.failure(
        'Request timed out. Please check your connection.',
      );
    } on SocketException catch (error) {
      debugPrint('CHECKOUT error $error');
      return const CheckoutResult.failure(
        'Unable to connect. Please check your internet.',
      );
    } on http.ClientException catch (error) {
      debugPrint('CHECKOUT error $error');
      return const CheckoutResult.failure(
        'Unable to connect. Please try again.',
      );
    } on FormatException catch (error) {
      debugPrint('CHECKOUT error $error');
      return CheckoutResult.failure(error.message);
    } catch (error) {
      debugPrint('CHECKOUT error $error');
      return CheckoutResult.failure(error.toString());
    } finally {
      submitting = false;
      notifyListeners();
    }
  }

  bool _checkoutAccepted(int statusCode, Map<String, dynamic> body) {
    if (statusCode < 200 || statusCode >= 300) return false;
    if (body['success'] == false || body['ok'] == false) return false;
    final status = body['status'];
    if (status is bool && !status) return false;
    if (status is num && status >= 400) return false;
    if (status is String) {
      final text = status.trim().toLowerCase();
      if (text == 'error' || text == 'failed' || text == 'failure') {
        return false;
      }
    }
    return true;
  }

  void _clearLocalCart(int shopId) {
    final current = cart;
    cart = ShopCart(
      shop: current?.shop.id == shopId
          ? current!.shop
          : CartShop(id: shopId, name: current?.shop.name ?? ''),
      items: const [],
      lineCount: 0,
      unitCount: 0,
      subtotal: '0',
      discountTotal: '0',
      taxTotal: '0',
      total: '0',
      canCheckout: false,
      issues: const [],
      updatedAt: DateTime.now(),
    );
    this.shopId = shopId;
    errorMessage = null;
  }

  Map<String, dynamic> _itemPayload({
    required int shopId,
    required int productId,
    required int qty,
    required double discountPercent,
    double? unitPrice,
    double? taxRate,
    bool includeProductId = true,
  }) {
    final payload = <String, dynamic>{
      'shop_id': shopId,
      'qty': qty,
      'discount_percent': PriceQuote.round2(discountPercent.clamp(0, 100)),
    };
    if (includeProductId) {
      payload['product_id'] = productId;
    }

    final price = unitPrice ?? 0;
    final rate = taxRate ?? 0;
    if (price > 0 || discountPercent > 0 || rate > 0) {
      final pricing = DiscountPricing(
        unitPrice: price,
        taxRate: rate,
        qty: qty,
        discountPercent: discountPercent,
      );
      payload.addAll(pricing.toApiFields());
    }
    return payload;
  }

  Map<String, dynamic> _checkoutPayload({
    required int shopId,
    required String remarks,
  }) {
    final lines = cart?.items ?? const <CartLine>[];
    final items = <Map<String, dynamic>>[];
    var subtotal = 0.0;
    var discountTotal = 0.0;
    var taxTotal = 0.0;
    var total = 0.0;

    for (final line in lines) {
      final percent = discountPercent(shopId, line.productId) > 0
          ? discountPercent(shopId, line.productId)
          : line.discountPercent;
      final pricing = DiscountPricing(
        unitPrice: double.tryParse(line.price) ?? 0,
        taxRate: double.tryParse(line.taxRate) ?? 0,
        qty: line.qty,
        discountPercent: percent,
      );
      items.add({
        'product_id': line.productId,
        'qty': line.qty,
        ...pricing.toApiFields(),
      });
      subtotal += pricing.subtotal;
      discountTotal += pricing.discount;
      taxTotal += pricing.tax;
      total += pricing.total;
    }

    return {
      'shop_id': shopId,
      'remarks': remarks,
      'discount_total': PriceQuote.round2(discountTotal).toStringAsFixed(2),
      'subtotal': PriceQuote.round2(subtotal).toStringAsFixed(2),
      'tax_total': PriceQuote.round2(taxTotal).toStringAsFixed(2),
      'total': PriceQuote.round2(total).toStringAsFixed(2),
      'items': items,
    };
  }

  String _failureMessage(Map<String, dynamic> body, String fallback) {
    final details = <String>[];
    final errors = body['errors'];
    if (errors is Map) {
      for (final value in errors.values) {
        if (value is List) {
          details.addAll(
            value.map((item) => item.toString().trim()).where((item) => item.isNotEmpty),
          );
        } else {
          final text = value?.toString().trim() ?? '';
          if (text.isNotEmpty) details.add(text);
        }
      }
    }
    final message = _text(body['message']);
    if (details.isEmpty) return message ?? fallback;
    if (message == null || details.contains(message)) return details.join('\n');
    return '$message\n${details.join('\n')}';
  }

  String? _text(dynamic value) {
    if (value is String) {
      final text = value.trim();
      return text.isEmpty ? null : text;
    }
    if (value is List) {
      final text = value
          .map((item) => item.toString().trim())
          .where((item) => item.isNotEmpty)
          .join('\n');
      return text.isEmpty ? null : text;
    }
    return null;
  }

  String? _orderLabel(Map<String, dynamic> body) {
    final data = body['data'];
    if (data is! Map<String, dynamic>) return null;
    final sources = <Map<String, dynamic>>[data];
    final order = data['order'];
    if (order is Map<String, dynamic>) sources.insert(0, order);
    for (final source in sources) {
      for (final key in ['order_no', 'order_number', 'number', 'code', 'id']) {
        final value = source[key];
        if (value == null) continue;
        final label = value.toString().trim();
        if (label.isNotEmpty && label != '0') return label;
      }
    }
    return null;
  }

  Future<CartAddResult> clear({
    required String token,
    String tokenType = 'Bearer',
    required int shopId,
  }) async {
    clearing = true;
    notifyListeners();
    try {
      final result = await _delete(
        uri: _cartUri.replace(queryParameters: {'shop_id': '$shopId'}),
        token: token,
        tokenType: tokenType,
        failureMessage: 'Could not clear the order.',
        successMessage: 'Order cleared.',
      );
      if (result.success) {
        await load(token: token, tokenType: tokenType, shopId: shopId);
      }
      return result;
    } finally {
      clearing = false;
      notifyListeners();
    }
  }

  Future<CartAddResult> _delete({
    required Uri uri,
    required String token,
    required String tokenType,
    required String failureMessage,
    required String successMessage,
  }) async {
    try {
      final response = await http
          .delete(uri, headers: _headers(token, tokenType))
          .timeout(const Duration(seconds: 30));
      final body = _decodeResponse(response.body);
      final message = body['message'] as String?;
      if (response.statusCode < 200 || response.statusCode >= 300) {
        return CartAddResult.failure(message ?? failureMessage);
      }
      return CartAddResult.success(message ?? successMessage);
    } on TimeoutException {
      return const CartAddResult.failure(
        'Request timed out. Please check your connection.',
      );
    } on SocketException {
      return const CartAddResult.failure(
        'Unable to connect. Please check your internet.',
      );
    } on http.ClientException {
      return const CartAddResult.failure(
        'Unable to connect. Please try again.',
      );
    } on FormatException catch (error) {
      return CartAddResult.failure(error.message);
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
