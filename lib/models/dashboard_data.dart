import 'attendance_record.dart';

class DashboardData {
  const DashboardData({
    required this.date,
    required this.staff,
    required this.distributor,
    required this.ordersToday,
    required this.collectionsToday,
    required this.expensesToday,
    required this.shopVisits,
    required this.attendance,
    required this.deliveries,
    required this.quickActions,
    required this.recentOrders,
  });

  final String? date;
  final DashboardStaff staff;
  final DashboardDistributor? distributor;
  final DashboardCountValue ordersToday;
  final DashboardCollection collectionsToday;
  final DashboardExpense expensesToday;
  final DashboardShopVisits shopVisits;
  final DashboardAttendance attendance;
  final List<DashboardListItem> deliveries;
  final DashboardQuickActions quickActions;
  final List<DashboardListItem> recentOrders;

  AttendanceSnapshot get attendanceSnapshot => AttendanceSnapshot(
    date: attendance.record?.date ?? date,
    status: attendance.status,
    record: attendance.record,
  );

  factory DashboardData.fromJson(Map<String, dynamic> json) {
    final data = json['data'] is Map<String, dynamic>
        ? json['data'] as Map<String, dynamic>
        : json;

    return DashboardData(
      date: data['date'] as String?,
      staff: data['staff'] is Map<String, dynamic>
          ? DashboardStaff.fromJson(data['staff'] as Map<String, dynamic>)
          : const DashboardStaff(id: null, name: '', email: '', role: ''),
      distributor: data['distributor'] is Map<String, dynamic>
          ? DashboardDistributor.fromJson(
              data['distributor'] as Map<String, dynamic>,
            )
          : null,
      ordersToday: DashboardCountValue.fromJson(
        _map(data['orders_today']),
        amountKey: 'value',
      ),
      collectionsToday: DashboardCollection.fromJson(
        _map(data['collections_today']),
      ),
      expensesToday: DashboardExpense.fromJson(_map(data['expenses_today'])),
      shopVisits: DashboardShopVisits.fromJson(_map(data['shop_visits'])),
      attendance: DashboardAttendance.fromJson(_map(data['attendance'])),
      deliveries: _items(data['deliveries']),
      quickActions: DashboardQuickActions.fromJson(_map(data['quick_actions'])),
      recentOrders: _items(data['recent_orders']),
    );
  }
}

class DashboardStaff {
  const DashboardStaff({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
  });

  final int? id;
  final String name;
  final String email;
  final String role;

  String get roleLabel {
    final trimmed = role.trim();
    if (trimmed.isEmpty) return 'Staff';
    final words = trimmed.split('_').where((part) => part.isNotEmpty);
    return words
        .map(
          (part) =>
              '${part[0].toUpperCase()}${part.substring(1).toLowerCase()}',
        )
        .join(' ');
  }

  factory DashboardStaff.fromJson(Map<String, dynamic> json) => DashboardStaff(
    id: _asInt(json['id']),
    name: json['name'] as String? ?? '',
    email: json['email'] as String? ?? '',
    role: json['role'] as String? ?? '',
  );
}

class DashboardDistributor {
  const DashboardDistributor({
    required this.id,
    required this.name,
    required this.area,
  });

  final int? id;
  final String name;
  final String area;

  String get label {
    final parts = [name.trim(), area.trim()].where((part) => part.isNotEmpty);
    return parts.join(' · ');
  }

  factory DashboardDistributor.fromJson(Map<String, dynamic> json) =>
      DashboardDistributor(
        id: _asInt(json['id']),
        name: json['name'] as String? ?? '',
        area: json['area'] as String? ?? '',
      );
}

class DashboardCountValue {
  const DashboardCountValue({required this.count, required this.amount});

  final int count;
  final String amount;

  factory DashboardCountValue.fromJson(
    Map<String, dynamic> json, {
    required String amountKey,
  }) => DashboardCountValue(
    count: _asInt(json['count']) ?? 0,
    amount: _asMoney(json[amountKey]),
  );
}

class DashboardCollection {
  const DashboardCollection({
    required this.count,
    required this.amount,
    required this.pendingVerification,
  });

  final int count;
  final String amount;
  final String pendingVerification;

  factory DashboardCollection.fromJson(Map<String, dynamic> json) =>
      DashboardCollection(
        count: _asInt(json['count']) ?? 0,
        amount: _asMoney(json['amount']),
        pendingVerification: _asMoney(json['pending_verification']),
      );
}

class DashboardExpense {
  const DashboardExpense({required this.submitted, required this.approved});

  final String submitted;
  final String approved;

  factory DashboardExpense.fromJson(Map<String, dynamic> json) =>
      DashboardExpense(
        submitted: _asMoney(json['submitted']),
        approved: _asMoney(json['approved']),
      );
}

class DashboardShopVisits {
  const DashboardShopVisits({
    required this.tracked,
    required this.shopsServedToday,
  });

  final bool tracked;
  final int shopsServedToday;

  factory DashboardShopVisits.fromJson(Map<String, dynamic> json) =>
      DashboardShopVisits(
        tracked: json['tracked'] as bool? ?? false,
        shopsServedToday: _asInt(json['shops_served_today']) ?? 0,
      );
}

class DashboardAttendance {
  const DashboardAttendance({
    required this.status,
    required this.record,
    required this.geofenceConfigured,
    required this.geofenceMode,
  });

  final String status;
  final AttendanceRecord? record;
  final bool geofenceConfigured;
  final String geofenceMode;

  factory DashboardAttendance.fromJson(Map<String, dynamic> json) {
    final geofence = _map(json['geofence']);
    return DashboardAttendance(
      status: json['status'] as String? ?? '',
      record: json['record'] is Map<String, dynamic>
          ? AttendanceRecord.fromJson(json['record'] as Map<String, dynamic>)
          : null,
      geofenceConfigured: geofence['configured'] as bool? ?? false,
      geofenceMode: geofence['mode'] as String? ?? '',
    );
  }
}

class DashboardQuickActions {
  const DashboardQuickActions({
    required this.newOrder,
    required this.collection,
    required this.expense,
    required this.checkIn,
    required this.checkOut,
  });

  final DashboardAction newOrder;
  final DashboardAction collection;
  final DashboardAction expense;
  final DashboardAction checkIn;
  final DashboardAction checkOut;

  factory DashboardQuickActions.fromJson(Map<String, dynamic> json) =>
      DashboardQuickActions(
        newOrder: DashboardAction.fromJson(json['new_order']),
        collection: DashboardAction.fromJson(json['collection']),
        expense: DashboardAction.fromJson(json['expense']),
        checkIn: DashboardAction.fromJson(json['check_in']),
        checkOut: DashboardAction.fromJson(json['check_out']),
      );
}

class DashboardAction {
  const DashboardAction({required this.enabled, required this.reason});

  final bool enabled;
  final String? reason;

  String get reasonLabel {
    switch (reason) {
      case 'already_checked_in':
        return 'Already punched in today';
      case 'checked_out':
        return 'Already punched out today';
      case 'not_checked_in':
        return 'Punch in before continuing';
      case null:
      case '':
        return 'This action is not available right now';
      default:
        return reason!.replaceAll('_', ' ');
    }
  }

  factory DashboardAction.fromJson(dynamic json) {
    if (json is! Map<String, dynamic>) {
      return const DashboardAction(enabled: true, reason: null);
    }
    return DashboardAction(
      enabled: json['enabled'] as bool? ?? true,
      reason: json['reason'] as String?,
    );
  }
}

class DashboardListItem {
  const DashboardListItem({
    required this.id,
    required this.title,
    required this.amount,
    required this.status,
  });

  final int? id;
  final String title;
  final String amount;
  final String status;

  factory DashboardListItem.fromJson(Map<String, dynamic> json) {
    final id = _asInt(json['id']);
    final title =
        _firstString(json, const [
          'party_name',
          'party',
          'customer_name',
          'customer',
          'shop_name',
          'shop',
          'name',
          'title',
        ]) ??
        (id == null ? 'Order' : 'Order #$id');

    return DashboardListItem(
      id: id,
      title: title,
      amount: formatInr(
        json['amount'] ??
            json['total'] ??
            json['value'] ??
            json['grand_total'] ??
            json['order_value'],
      ),
      status:
          _firstString(json, const [
            'status',
            'order_status',
            'delivery_status',
          ]) ??
          '',
    );
  }
}

String formatInr(dynamic raw) {
  final number = switch (raw) {
    num value => value.toDouble(),
    String value => double.tryParse(value.trim()) ?? 0,
    _ => 0.0,
  };
  final negative = number < 0;
  final fixed = number.abs().toStringAsFixed(2);
  final parts = fixed.split('.');
  final digits = parts[0];
  final decimals = parts[1];
  final grouped = _groupIndian(digits);
  return '${negative ? '-' : ''}₹ $grouped.$decimals';
}

String _groupIndian(String digits) {
  if (digits.length <= 3) return digits;
  final head = digits.substring(0, digits.length - 3);
  final tail = digits.substring(digits.length - 3);
  final buffer = StringBuffer();
  for (var index = 0; index < head.length; index++) {
    final remaining = head.length - index;
    if (index > 0 && remaining.isEven) buffer.write(',');
    buffer.write(head[index]);
  }
  return '$buffer,$tail';
}

Map<String, dynamic> _map(dynamic value) =>
    value is Map<String, dynamic> ? value : const <String, dynamic>{};

List<DashboardListItem> _items(dynamic value) {
  if (value is! List) return const [];
  return value
      .whereType<Map<String, dynamic>>()
      .map(DashboardListItem.fromJson)
      .toList(growable: false);
}

String _asMoney(dynamic value) {
  if (value is num) return value.toString();
  if (value is String) return value;
  return '0';
}

int? _asInt(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.round();
  if (value is String) return int.tryParse(value);
  return null;
}

String? _firstString(Map<String, dynamic> json, List<String> keys) {
  for (final key in keys) {
    final value = json[key];
    if (value is String && value.trim().isNotEmpty) return value.trim();
  }
  return null;
}
