import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../models/party.dart';

class PartyCreateResult {
  const PartyCreateResult.success(this.party, [this.message])
    : success = true;
  const PartyCreateResult.failure(this.message)
    : success = false,
      party = null;

  final bool success;
  final Party? party;
  final String? message;
}

class PartyProvider extends ChangeNotifier {
  static const String _path = 'https://slhomeopharma.com/api/app/parties';
  static const int _perPage = 50;

  List<Party> parties = const [];
  bool loading = false;
  bool loadingMore = false;
  bool creating = false;
  bool hasMore = false;
  String? errorMessage;
  String _search = '';
  String _area = '';
  int _page = 1;
  int _ticket = 0;

  String get search => _search;

  void clear() {
    _ticket++;
    parties = const [];
    loading = false;
    loadingMore = false;
    creating = false;
    hasMore = false;
    errorMessage = null;
    _search = '';
    _area = '';
    _page = 1;
    notifyListeners();
  }

  Future<PartyCreateResult> create({
    required String token,
    String tokenType = 'Bearer',
    required String name,
    required String owner,
    required String phone,
    required String area,
    required String address,
  }) async {
    final trimmedName = name.trim();
    final trimmedOwner = owner.trim();
    final trimmedPhone = phone.trim();
    final trimmedArea = area.trim();
    final trimmedAddress = address.trim();

    if (trimmedName.isEmpty) {
      return const PartyCreateResult.failure('Please enter the shop name.');
    }
    if (trimmedOwner.isEmpty) {
      return const PartyCreateResult.failure('Please enter the owner name.');
    }
    if (trimmedPhone.isEmpty) {
      return const PartyCreateResult.failure(
        'Please enter the mobile number.',
      );
    }
    if (trimmedPhone.length != 10 ||
        !RegExp(r'^[6-9]\d{9}$').hasMatch(trimmedPhone)) {
      return const PartyCreateResult.failure(
        'Please enter a valid 10-digit mobile number.',
      );
    }
    if (trimmedArea.isEmpty) {
      return const PartyCreateResult.failure('Please enter the area.');
    }
    if (trimmedAddress.isEmpty) {
      return const PartyCreateResult.failure('Please enter the address.');
    }

    final payload = {
      'name': trimmedName,
      'owner': trimmedOwner,
      'phone': trimmedPhone,
      'area': trimmedArea,
      'address': trimmedAddress,
    };

    creating = true;
    notifyListeners();
    try {
      final uri = Uri.parse(_path);
      final idempotencyKey = _idempotencyKey();
      final headers = _headers(token, tokenType)
        ..['Idempotency-Key'] = idempotencyKey;
      debugPrint('PARTY POST $uri');
      debugPrint('PARTY header Idempotency-Key $idempotencyKey');
      debugPrint('PARTY body $payload');
      final response = await http
          .post(
            uri,
            headers: headers,
            body: jsonEncode(payload),
          )
          .timeout(const Duration(seconds: 30));
      debugPrint('PARTY status ${response.statusCode}');
      debugPrint('PARTY response ${response.body}');
      final body = _decodeResponse(response.body);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        final error = _message(body, 'Could not add the shop.');
        debugPrint('PARTY error $error');
        return PartyCreateResult.failure(error);
      }

      final party = _partyFromBody(body) ??
          Party(
            id: DateTime.now().millisecondsSinceEpoch,
            name: trimmedName,
            owner: trimmedOwner,
            phone: trimmedPhone,
            area: trimmedArea,
            address: trimmedAddress,
            creditLimit: 0,
            paymentTermsDays: 0,
          );
      parties = [party, ...parties.where((item) => item.id != party.id)];
      notifyListeners();
      return PartyCreateResult.success(
        party,
        _text(body['message']) ?? 'Shop added successfully.',
      );
    } on TimeoutException catch (error) {
      debugPrint('PARTY error $error');
      return const PartyCreateResult.failure(
        'Request timed out. Please check your connection.',
      );
    } on SocketException catch (error) {
      debugPrint('PARTY error $error');
      return const PartyCreateResult.failure(
        'Unable to connect. Please check your internet.',
      );
    } on http.ClientException catch (error) {
      debugPrint('PARTY error $error');
      return const PartyCreateResult.failure(
        'Unable to connect. Please try again.',
      );
    } on FormatException catch (error) {
      debugPrint('PARTY error $error');
      return PartyCreateResult.failure(error.message);
    } catch (error) {
      debugPrint('PARTY error $error');
      return PartyCreateResult.failure(error.toString());
    } finally {
      creating = false;
      notifyListeners();
    }
  }

  Party? _partyFromBody(Map<String, dynamic> body) {
    final data = body['data'];
    if (data is Map<String, dynamic>) {
      try {
        return Party.fromJson(data);
      } catch (_) {}
    }
    return null;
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

  String _idempotencyKey() {
    const alphabet =
        'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_';
    final random = Random.secure();
    return List.generate(
      24,
      (_) => alphabet[random.nextInt(alphabet.length)],
    ).join();
  }

  /// Loads the first page of parties, replacing the current list.
  Future<void> fetch({
    required String token,
    String tokenType = 'Bearer',
    String search = '',
    String area = '',
  }) async {
    final ticket = ++_ticket;
    _search = search.trim();
    _area = area.trim();
    loading = true;
    loadingMore = false;
    errorMessage = null;
    notifyListeners();

    final result = await _request(token: token, tokenType: tokenType, page: 1);
    if (ticket != _ticket) return;

    if (result.page != null) {
      parties = result.page!.parties;
      hasMore = result.page!.hasMore;
      _page = result.page!.currentPage;
    }
    errorMessage = result.error;
    loading = false;
    notifyListeners();
  }

  /// Appends the next page for the current search, if there is one.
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
      parties = [...parties, ...result.page!.parties];
      hasMore = result.page!.hasMore;
      _page = result.page!.currentPage;
    }
    errorMessage = result.error;
    loadingMore = false;
    notifyListeners();
  }

  Future<_PartyFetch> _request({
    required String token,
    required String tokenType,
    required int page,
  }) async {
    final uri = Uri.parse(_path).replace(
      queryParameters: {
        'search': _search,
        'area': _area,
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
        return _PartyFetch.error(
          body['message'] as String? ?? 'Could not load parties.',
        );
      }
      if (body['data'] is! List) {
        return const _PartyFetch.error('Party response is missing data.');
      }
      return _PartyFetch.page(PartyListResult.fromJson(body));
    } on TimeoutException {
      return const _PartyFetch.error(
        'Request timed out. Please check your connection.',
      );
    } on SocketException {
      return const _PartyFetch.error(
        'Unable to connect. Please check your internet.',
      );
    } on http.ClientException {
      return const _PartyFetch.error('Unable to connect. Please try again.');
    } on FormatException catch (error) {
      return _PartyFetch.error(error.message);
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

class _PartyFetch {
  const _PartyFetch.page(PartyListResult this.page) : error = null;
  const _PartyFetch.error(String this.error) : page = null;

  final PartyListResult? page;
  final String? error;
}
