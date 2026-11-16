import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class CollectionResult {
  const CollectionResult.success([this.message = 'Collection saved.'])
    : success = true;
  const CollectionResult.failure(this.message) : success = false;

  final bool success;
  final String message;
}

class CollectionProvider extends ChangeNotifier {
  static final Uri _uri = Uri.parse(
    'https://slhomeopharma.com/api/app/collections',
  );

  bool submitting = false;

  void clear() {
    submitting = false;
    notifyListeners();
  }

  Future<CollectionResult> save({
    required String token,
    String tokenType = 'Bearer',
    required int shopId,
    required String amount,
    required String method,
    required String? reference,
    required String remarks,
    required String collectedAt,
    List<Map<String, String>> allocations = const [],
  }) async {
    submitting = true;
    notifyListeners();
    final payload = {
      'shop_id': shopId,
      'amount': amount,
      'method': method,
      'reference': reference,
      'remarks': remarks,
      'collected_at': collectedAt,
      'allocations': allocations,
    };
    try {
      final idempotencyKey = _idempotencyKey();
      final headers = _headers(token, tokenType)
        ..['Idempotency-Key'] = idempotencyKey;
      debugPrint('COLLECTION POST $_uri');
      debugPrint('COLLECTION header Idempotency-Key $idempotencyKey');
      debugPrint('COLLECTION body $payload');
      final response = await http
          .post(
            _uri,
            headers: headers,
            body: jsonEncode(payload),
          )
          .timeout(const Duration(seconds: 30));
      debugPrint('COLLECTION status ${response.statusCode}');
      debugPrint('COLLECTION response ${response.body}');
      final body = _decode(response.body);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        final error = _message(body, 'Could not save the collection.');
        debugPrint('COLLECTION error $error');
        return CollectionResult.failure(error);
      }
      return CollectionResult.success(
        _text(body['message']) ?? 'Collection saved.',
      );
    } on TimeoutException catch (error) {
      debugPrint('COLLECTION error $error');
      return const CollectionResult.failure(
        'Request timed out. Please check your connection.',
      );
    } on SocketException catch (error) {
      debugPrint('COLLECTION error $error');
      return const CollectionResult.failure(
        'Unable to connect. Please check your internet.',
      );
    } on http.ClientException catch (error) {
      debugPrint('COLLECTION error $error');
      return const CollectionResult.failure(
        'Unable to connect. Please try again.',
      );
    } on FormatException catch (error) {
      debugPrint('COLLECTION error $error');
      return CollectionResult.failure(error.message);
    } catch (error) {
      debugPrint('COLLECTION error $error');
      return CollectionResult.failure(error.toString());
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
    if (value is! String) return null;
    final text = value.trim();
    return text.isEmpty ? null : text;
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
