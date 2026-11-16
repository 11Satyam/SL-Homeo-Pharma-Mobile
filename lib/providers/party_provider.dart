import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../models/party.dart';

class PartyProvider extends ChangeNotifier {
  static const String _path = 'https://slhomeopharma.com/api/app/parties';
  static const int _perPage = 50;

  List<Party> parties = const [];
  bool loading = false;
  bool loadingMore = false;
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
    hasMore = false;
    errorMessage = null;
    _search = '';
    _area = '';
    _page = 1;
    notifyListeners();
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
