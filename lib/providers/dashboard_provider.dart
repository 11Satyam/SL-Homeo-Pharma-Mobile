import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../models/dashboard_data.dart';

class DashboardProvider extends ChangeNotifier {
  static final Uri _uri = Uri.parse(
    'https://slhomeopharma.com/api/app/dashboard',
  );

  DashboardData? data;
  bool loading = false;
  String? errorMessage;
  int _ticket = 0;

  void invalidateInFlight() => _ticket++;

  void clear() {
    _ticket++;
    data = null;
    loading = false;
    errorMessage = null;
    notifyListeners();
  }

  Future<DashboardData?> refresh({
    required String token,
    String tokenType = 'Bearer',
  }) async {
    final ticket = ++_ticket;
    loading = true;
    errorMessage = null;
    notifyListeners();

    try {
      final response = await http
          .get(_uri, headers: _headers(token, tokenType))
          .timeout(const Duration(seconds: 30));
      if (ticket != _ticket) return null;

      final body = _decodeResponse(response.body);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        errorMessage =
            body['message'] as String? ?? 'Could not load the dashboard.';
        return null;
      }
      if (body['data'] is! Map<String, dynamic>) {
        errorMessage = 'Dashboard response is missing data.';
        return null;
      }

      data = DashboardData.fromJson(body);
      return data;
    } on TimeoutException {
      if (ticket != _ticket) return null;
      errorMessage = 'Request timed out. Please check your connection.';
      return null;
    } on SocketException {
      if (ticket != _ticket) return null;
      errorMessage = 'Unable to connect. Please check your internet.';
      return null;
    } on http.ClientException {
      if (ticket != _ticket) return null;
      errorMessage = 'Unable to connect. Please try again.';
      return null;
    } on FormatException catch (error) {
      if (ticket != _ticket) return null;
      errorMessage = error.message;
      return null;
    } finally {
      if (ticket == _ticket) {
        loading = false;
        notifyListeners();
      }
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
