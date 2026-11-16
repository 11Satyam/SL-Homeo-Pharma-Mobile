import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

import '../models/login_response.dart';

class AuthProvider extends ChangeNotifier {
  AuthProvider({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();

  static final Uri _loginUri = Uri.parse(
    'https://slhomeopharma.com/api/app/auth/login',
  );
  static const String _sessionKey = 'auth_session';

  final FlutterSecureStorage _storage;

  bool _isLoading = false;
  String? _errorMessage;
  LoginResponse? _loginResponse;

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  LoginResponse? get loginResponse => _loginResponse;
  String? get token => _loginResponse?.token;

  Future<bool> login({required String mobile, required String password}) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final response = await http
          .post(
            _loginUri,
            headers: const {
              'Accept': 'application/json',
              'Content-Type': 'application/json',
            },
            body: jsonEncode({'mobile': mobile, 'password': password}),
          )
          .timeout(const Duration(seconds: 30));

      final body = _decodeResponse(response.body);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        _errorMessage =
            body['message'] as String? ?? 'Login failed. Please try again.';
        return false;
      }

      final data = body['data'];
      if (data is! Map<String, dynamic>) {
        throw const FormatException('Login response data is missing.');
      }

      _loginResponse = LoginResponse.fromJson(data);
      await _saveSession(data);
      return true;
    } on TimeoutException {
      _errorMessage = 'Request timed out. Please check your connection.';
      return false;
    } on SocketException {
      _errorMessage = 'Unable to connect. Please check your internet.';
      return false;
    } on http.ClientException {
      _errorMessage = 'Unable to connect. Please try again.';
      return false;
    } on FormatException catch (error) {
      _errorMessage = error.message;
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Restores a previously saved session. Returns false (and clears any
  /// stored data) when there is no session, it has expired, or it cannot be
  /// read.
  Future<bool> restoreSession() async {
    try {
      final stored = await _storage.read(key: _sessionKey);
      if (stored == null) return false;

      final decoded = jsonDecode(stored);
      if (decoded is! Map<String, dynamic>) {
        throw const FormatException('Stored session is invalid.');
      }

      final session = LoginResponse.fromJson(decoded);
      final expiresAt = session.expiresAt;
      if (expiresAt != null && !expiresAt.isAfter(DateTime.now())) {
        await _clearSession();
        return false;
      }

      _loginResponse = session;
      notifyListeners();
      return true;
    } catch (error) {
      debugPrint('Failed to restore session: $error');
      await _clearSession();
      return false;
    }
  }

  Future<void> logout() async {
    _loginResponse = null;
    _errorMessage = null;
    notifyListeners();
    await _clearSession();
  }

  Future<void> _saveSession(Map<String, dynamic> data) async {
    try {
      await _storage.write(key: _sessionKey, value: jsonEncode(data));
    } catch (error) {
      // Login still succeeds; the user will just need to log in next launch.
      debugPrint('Failed to save session: $error');
    }
  }

  Future<void> _clearSession() async {
    try {
      await _storage.delete(key: _sessionKey);
    } catch (error) {
      debugPrint('Failed to clear session: $error');
    }
  }

  Map<String, dynamic> _decodeResponse(String responseBody) {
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
