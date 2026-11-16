class AttendanceSnapshot {
  const AttendanceSnapshot({
    required this.date,
    required this.status,
    required this.record,
  });

  final String? date;
  final String status;
  final AttendanceRecord? record;

  bool get isPunchedOut {
    final value = status.toLowerCase();
    return record?.checkOut != null || value == 'checked_out';
  }

  bool get isPunchedIn {
    if (isPunchedOut) return false;
    final value = status.toLowerCase();
    return record?.checkIn != null || value == 'checked_in';
  }
}

class AttendanceRecord {
  const AttendanceRecord({
    required this.id,
    required this.date,
    required this.status,
    required this.checkIn,
    required this.checkOut,
    required this.workedMinutes,
    required this.remarks,
  });

  final int? id;
  final String? date;
  final String status;
  final PunchEvent? checkIn;
  final PunchEvent? checkOut;
  final int? workedMinutes;
  final String? remarks;

  factory AttendanceRecord.fromJson(Map<String, dynamic> json) {
    final source = json['record'] is Map<String, dynamic>
        ? json['record'] as Map<String, dynamic>
        : json;

    return AttendanceRecord(
      id: asInt(source['id']),
      date: source['date'] as String? ?? json['date'] as String?,
      status: source['status'] as String? ?? json['status'] as String? ?? '',
      checkIn: source['check_in'] is Map<String, dynamic>
          ? PunchEvent.fromJson(source['check_in'] as Map<String, dynamic>)
          : null,
      checkOut: source['check_out'] is Map<String, dynamic>
          ? PunchEvent.fromJson(source['check_out'] as Map<String, dynamic>)
          : null,
      workedMinutes: asInt(source['worked_minutes']),
      remarks: source['remarks'] as String?,
    );
  }
}

class PunchEvent {
  const PunchEvent({
    required this.at,
    required this.clientAt,
    required this.latitude,
    required this.longitude,
    required this.accuracyM,
    required this.distanceM,
    required this.withinGeofence,
  });

  final DateTime? at;
  final DateTime? clientAt;
  final double? latitude;
  final double? longitude;
  final double? accuracyM;
  final double? distanceM;
  final bool? withinGeofence;

  DateTime? get displayTime => at ?? clientAt;

  factory PunchEvent.fromJson(Map<String, dynamic> json) {
    final location = json['location'] is Map<String, dynamic>
        ? json['location'] as Map<String, dynamic>
        : const <String, dynamic>{};

    return PunchEvent(
      at: _parseDateTime(json['at']),
      clientAt: _parseDateTime(json['client_at']),
      latitude: asDouble(location['latitude']),
      longitude: asDouble(location['longitude']),
      accuracyM: asDouble(location['accuracy_m']),
      distanceM: asDouble(json['distance_m']),
      withinGeofence: json['within_geofence'] as bool?,
    );
  }
}

class AttendanceSummary {
  const AttendanceSummary({
    required this.present,
    required this.absent,
    required this.lateCount,
    required this.halfDays,
    required this.workingMinutes,
    required this.workingHoursLabel,
  });

  final int? present;
  final int? absent;
  final int? lateCount;
  final int? halfDays;
  final int? workingMinutes;
  final String? workingHoursLabel;

  bool get hasAny =>
      present != null ||
      absent != null ||
      lateCount != null ||
      halfDays != null ||
      workingMinutes != null ||
      (workingHoursLabel != null && workingHoursLabel!.isNotEmpty);

  factory AttendanceSummary.fromJson(Map<String, dynamic> json) {
    final hours = json['working_hours'];
    return AttendanceSummary(
      present: _firstInt(json, const [
        'present',
        'present_days',
        'total_present',
      ]),
      absent: _firstInt(json, const ['absent', 'absent_days', 'total_absent']),
      lateCount: _firstInt(json, const ['late', 'late_days', 'total_late']),
      halfDays: _firstInt(json, const [
        'half_days',
        'half_day',
        'total_half_days',
      ]),
      workingMinutes: _firstInt(json, const [
        'working_minutes',
        'worked_minutes',
        'total_worked_minutes',
      ]),
      workingHoursLabel: hours is String && hours.trim().isNotEmpty
          ? hours.trim()
          : null,
    );
  }
}

class AttendanceHistory {
  const AttendanceHistory({required this.records, required this.summary});

  final List<AttendanceRecord> records;
  final AttendanceSummary? summary;
}

AttendanceSnapshot parseAttendanceSnapshot(Map<String, dynamic> body) {
  final data = body['data'];
  if (data is! Map<String, dynamic>) {
    throw const FormatException('Attendance response is missing data.');
  }

  if (data.containsKey('record')) {
    final rawRecord = data['record'];
    final record = rawRecord is Map<String, dynamic>
        ? AttendanceRecord.fromJson(rawRecord)
        : null;
    return AttendanceSnapshot(
      date: data['date'] as String? ?? record?.date,
      status: data['status'] as String? ?? record?.status ?? '',
      record: record,
    );
  }

  if (data.containsKey('check_in') || data.containsKey('id')) {
    final record = AttendanceRecord.fromJson(data);
    return AttendanceSnapshot(
      date: record.date,
      status: record.status,
      record: record.checkIn == null && record.id == null ? null : record,
    );
  }

  return AttendanceSnapshot(
    date: data['date'] as String?,
    status: data['status'] as String? ?? '',
    record: null,
  );
}

AttendanceHistory parseAttendanceHistory(Map<String, dynamic> body) {
  final data = body['data'];
  List<dynamic>? items;
  Map<String, dynamic>? summaryJson;

  if (data is List) {
    items = data;
  } else if (data is Map<String, dynamic>) {
    summaryJson = _summaryMap(data);
    items = _recordList(data);
  }

  final records = <AttendanceRecord>[];
  if (items != null) {
    for (final item in items) {
      if (item is Map<String, dynamic>) {
        records.add(AttendanceRecord.fromJson(item));
      }
    }
  }

  records.sort((a, b) => (b.date ?? '').compareTo(a.date ?? ''));

  final summary = summaryJson == null
      ? null
      : AttendanceSummary.fromJson(summaryJson);

  return AttendanceHistory(
    records: records,
    summary: summary != null && summary.hasAny ? summary : null,
  );
}

List<dynamic>? _recordList(Map<String, dynamic> data) {
  const keys = [
    'records',
    'items',
    'history',
    'attendance',
    'days',
    'rows',
    'data',
  ];
  for (final key in keys) {
    final value = data[key];
    if (value is List) return value;
  }
  return null;
}

Map<String, dynamic>? _summaryMap(Map<String, dynamic> data) {
  for (final key in const ['summary', 'overview', 'stats']) {
    final value = data[key];
    if (value is Map<String, dynamic>) return value;
  }
  if (_firstInt(data, const ['present', 'absent', 'late', 'half_days']) !=
          null ||
      data['working_hours'] is String) {
    return data;
  }
  return null;
}

int? _firstInt(Map<String, dynamic> json, List<String> keys) {
  for (final key in keys) {
    final value = asInt(json[key]);
    if (value != null) return value;
  }
  return null;
}

int? asInt(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.round();
  if (value is String) return int.tryParse(value);
  return null;
}

double? asDouble(dynamic value) {
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value);
  return null;
}

DateTime? _parseDateTime(dynamic value) {
  if (value is! String || value.isEmpty) return null;
  return DateTime.tryParse(value);
}
