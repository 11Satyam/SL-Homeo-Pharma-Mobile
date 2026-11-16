import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../core/attendance_format.dart';
import '../models/attendance_record.dart';
import '../services/device_location.dart';

class PunchResult {
  const PunchResult({
    required this.success,
    required this.message,
    this.prompt = LocationPrompt.none,
  });

  final bool success;
  final String message;
  final LocationPrompt prompt;
}

class AttendanceProvider extends ChangeNotifier {
  static final Uri _todayUri = Uri.parse(
    'https://slhomeopharma.com/api/app/attendance/today',
  );
  static final Uri _historyUri = Uri.parse(
    'https://slhomeopharma.com/api/app/attendance/history',
  );
  static final Uri _checkInUri = Uri.parse(
    'https://slhomeopharma.com/api/app/attendance/check-in',
  );
  static final Uri _checkOutUri = Uri.parse(
    'https://slhomeopharma.com/api/app/attendance/check-out',
  );

  AttendanceSnapshot? today;
  List<AttendanceRecord> history = const [];
  AttendanceSummary? summary;
  bool loading = false;
  bool punching = false;
  String? errorMessage;
  int _ticket = 0;

  void applySnapshot(AttendanceSnapshot snapshot) {
    if (punching) return;
    today = snapshot;
    notifyListeners();
  }

  void clear() {
    _ticket++;
    today = null;
    history = const [];
    summary = null;
    loading = false;
    punching = false;
    errorMessage = null;
    notifyListeners();
  }

  Future<void> refresh({
    required String token,
    String tokenType = 'Bearer',
  }) async {
    if (punching) return;
    final ticket = ++_ticket;
    loading = true;
    errorMessage = null;
    notifyListeners();

    final todayResult = await _fetchToday(token: token, tokenType: tokenType);
    if (ticket != _ticket) return;
    if (todayResult.snapshot != null) today = todayResult.snapshot;

    final historyResult = await _fetchHistory(
      token: token,
      tokenType: tokenType,
    );
    if (ticket != _ticket) return;
    if (historyResult.history != null) {
      history = historyResult.history!;
      summary = historyResult.summary;
    }

    errorMessage = todayResult.error ?? historyResult.error;
    loading = false;
    notifyListeners();
  }

  Future<PunchResult> checkIn({
    required String token,
    String tokenType = 'Bearer',
  }) {
    return _punch(
      uri: _checkInUri,
      token: token,
      tokenType: tokenType,
      successMessage: 'Punched in successfully.',
    );
  }

  Future<PunchResult> checkOut({
    required String token,
    String tokenType = 'Bearer',
  }) {
    return _punch(
      uri: _checkOutUri,
      token: token,
      tokenType: tokenType,
      successMessage: 'Punched out successfully.',
    );
  }

  Future<PunchResult> _punch({
    required Uri uri,
    required String token,
    required String tokenType,
    required String successMessage,
  }) async {
    final ticket = ++_ticket;
    punching = true;
    errorMessage = null;
    notifyListeners();

    try {
      final location = await readCurrentLocation();
      final accuracy = location.accuracyM.isFinite
          ? location.accuracyM.round()
          : 0;
      final response = await http
          .post(
            uri,
            headers: _headers(token, tokenType),
            body: jsonEncode({
              'latitude': location.latitude,
              'longitude': location.longitude,
              'accuracy_m': accuracy,
              'client_timestamp': clientTimestamp(),
              'remarks': '',
            }),
          )
          .timeout(const Duration(seconds: 30));

      if (ticket != _ticket) {
        return const PunchResult(success: false, message: 'Please try again.');
      }

      final body = _decodeResponse(response.body);
      final applied = _applySnapshot(body);
      final message = body['message'] as String?;
      final code = body['code'] as String?;
      final ok = response.statusCode >= 200 && response.statusCode < 300;

      if (!ok && !applied) {
        final failure = message ?? 'Could not update attendance.';
        errorMessage = failure;
        return PunchResult(success: false, message: failure);
      }

      unawaited(
        _refreshHistory(token: token, tokenType: tokenType, ticket: ticket),
      );

      if (code == 'attendance_conflict') {
        return PunchResult(
          success: applied,
          message: message ?? 'Attendance is already marked for today.',
        );
      }

      return PunchResult(success: true, message: message ?? successMessage);
    } on LocationFailure catch (error) {
      return PunchResult(
        success: false,
        message: error.message,
        prompt: error.prompt,
      );
    } on TimeoutException {
      return const PunchResult(
        success: false,
        message: 'Request timed out. Please check your connection.',
      );
    } on SocketException {
      return const PunchResult(
        success: false,
        message: 'Unable to connect. Please check your internet.',
      );
    } on http.ClientException {
      return const PunchResult(
        success: false,
        message: 'Unable to connect. Please try again.',
      );
    } on FormatException catch (error) {
      return PunchResult(success: false, message: error.message);
    } finally {
      punching = false;
      loading = false;
      notifyListeners();
    }
  }

  Future<_TodayFetch> _fetchToday({
    required String token,
    required String tokenType,
  }) async {
    try {
      final response = await http
          .get(_todayUri, headers: _headers(token, tokenType))
          .timeout(const Duration(seconds: 30));
      if (response.statusCode == 404) return const _TodayFetch();
      final body = _decodeResponse(response.body);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        return _TodayFetch(
          error:
              body['message'] as String? ??
              'Could not load today\'s attendance.',
        );
      }
      if (body['data'] is! Map<String, dynamic>) return const _TodayFetch();
      return _TodayFetch(snapshot: parseAttendanceSnapshot(body));
    } on TimeoutException {
      return const _TodayFetch(error: 'Could not load today\'s attendance.');
    } on SocketException {
      return const _TodayFetch(
        error: 'Unable to connect. Please check your internet.',
      );
    } on http.ClientException {
      return const _TodayFetch(error: 'Unable to connect. Please try again.');
    } on FormatException catch (error) {
      return _TodayFetch(error: error.message);
    }
  }

  Future<void> _refreshHistory({
    required String token,
    required String tokenType,
    required int ticket,
  }) async {
    final result = await _fetchHistory(token: token, tokenType: tokenType);
    if (ticket != _ticket) return;
    if (result.history != null) {
      history = result.history!;
      summary = result.summary;
    }
    if (result.error != null) errorMessage = result.error;
    notifyListeners();
  }

  Future<_HistoryFetch> _fetchHistory({
    required String token,
    required String tokenType,
  }) async {
    try {
      var response = await http
          .get(_historyUri, headers: _headers(token, tokenType))
          .timeout(const Duration(seconds: 30));

      if (response.statusCode == 422) {
        final now = DateTime.now();
        final month = '${now.year}-${now.month.toString().padLeft(2, '0')}';
        response = await http
            .get(
              _historyUri.replace(queryParameters: {'month': month}),
              headers: _headers(token, tokenType),
            )
            .timeout(const Duration(seconds: 30));
      }

      if (response.statusCode == 404) {
        return const _HistoryFetch(history: []);
      }

      final body = _decodeResponse(response.body);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        return _HistoryFetch(
          error:
              body['message'] as String? ??
              'Could not load attendance history.',
        );
      }

      final parsed = parseAttendanceHistory(body);
      return _HistoryFetch(history: parsed.records, summary: parsed.summary);
    } on TimeoutException {
      return const _HistoryFetch(error: 'Could not load attendance history.');
    } on SocketException {
      return const _HistoryFetch(
        error: 'Unable to connect. Please check your internet.',
      );
    } on http.ClientException {
      return const _HistoryFetch(error: 'Unable to connect. Please try again.');
    } on FormatException catch (error) {
      return _HistoryFetch(error: error.message);
    }
  }

  bool _applySnapshot(Map<String, dynamic> body) {
    if (body['data'] is! Map<String, dynamic>) return false;
    today = parseAttendanceSnapshot(body);
    return true;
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

class _TodayFetch {
  const _TodayFetch({this.snapshot, this.error});

  final AttendanceSnapshot? snapshot;
  final String? error;
}

class _HistoryFetch {
  const _HistoryFetch({this.history, this.summary, this.error});

  final List<AttendanceRecord>? history;
  final AttendanceSummary? summary;
  final String? error;
}
