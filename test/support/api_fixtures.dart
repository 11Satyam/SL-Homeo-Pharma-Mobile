import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// Realistic API responses for layout tests. Names and amounts are
/// deliberately long/large so overflow problems show up.
const longShop = 'Shree Ganesh Medical & General Store (Wholesale)';
const longProduct = 'Gastro-Z Plus Digestive Enzyme Syrup 200ml Family Pack';

const _now = '2026-11-16T09:15:00+05:30';

Map<String, dynamic> loginSession() => {
  'token': 'test-token',
  'token_type': 'Bearer',
  'user': {
    'id': 1,
    'name': 'Rahul Kumar Srivastava',
    'email': 'rahul.srivastava@slhomeopharma.com',
    'mobile': '9876543210',
    'role': 'field_sales',
    'status': 'active',
  },
  'distributor': {
    'id': 1,
    'name': 'SL Homoeo Pharma Distributors Pvt Ltd',
    'area': 'Lucknow North',
    'phone': '9876543210',
    'status': 'active',
  },
  'permissions': <String>[],
};

Map<String, dynamic> _party(int id, String name) => {
  'id': id,
  'name': name,
  'owner': 'Ramesh Chandra Gupta',
  'phone': '8960443185',
  'area': 'Gomti Nagar Extension, Lucknow',
  'address': 'Shop No. 14, Bargwan Market, Chopan Road, Sonbhadra, UP 231205',
  'credit_limit': '150000.00',
  'payment_terms_days': 15,
};

Map<String, dynamic> _product(int id, String name, {int qty = 0}) => {
  'id': id,
  'name': name,
  'sku': 'SLH-GZP-200-$id',
  'category': 'Neck Pain / Cervical Spondylitis',
  'unit': 'bottle',
  'selling_price': '250000.00',
  'tax_rate': '12.00',
  'price_incl_tax': '280000.00',
  'available_qty': qty,
  'tracking': 'quantity',
};

Map<String, dynamic> _meta(int total) => {
  'current_page': 1,
  'last_page': 1,
  'per_page': 50,
  'total': total,
};

Map<String, dynamic> _punch(String at) => {
  'at': at,
  'client_at': at,
  'location': {'latitude': 26.87, 'longitude': 80.95346, 'accuracy_m': 64},
  'distance_m': 1250.5,
  'within_geofence': false,
};

Map<String, dynamic> _attendanceRecord(String date, {bool out = true}) => {
  'id': date.hashCode,
  'date': date,
  'status': out ? 'checked_out' : 'checked_in',
  'check_in': _punch('${date}T09:15:00+05:30'),
  'check_out': out ? _punch('${date}T19:45:00+05:30') : null,
  'worked_minutes': out ? 630 : null,
  'remarks': null,
};

Map<String, dynamic> _orderItem(int id) => {
  'id': id,
  'product_id': id,
  'name': longProduct,
  'sku': 'SLH-GZP-200',
  'unit': 'bottle',
  'qty': 1200,
  'delivered_qty': 0,
  'price': '250000.00',
  'tax_rate': '12.00',
  'discount': '12500.00',
  'subtotal': '300000000.00',
  'tax': '36000000.00',
  'total': '336000000.00',
};

Map<String, dynamic> _order(int id, String status) => {
  'id': id,
  'number': 'SO-2026-11-000$id',
  'status': status,
  'shop': {'id': 1, 'name': longShop},
  'staff': {'id': 1, 'name': 'Rahul Kumar Srivastava'},
  'items': [_orderItem(1), _orderItem(2)],
  'subtotal': '600000000.00',
  'discount_total': '25000.00',
  'tax_total': '72000000.00',
  'total': '671975000.00',
  'invoice': 'INV-2026-000123',
  'remarks': 'Deliver before 11 AM. Collect old stock for return.',
  'failure_reason': status == 'failed' ? 'Shop closed on delivery' : null,
  'created_at': _now,
  'delivered_at': null,
};

Map<String, dynamic> _collection(int id, String status) => {
  'id': id,
  'receipt_number': 'RCPT-2026-11-0000$id',
  'shop': {'id': 1, 'name': longShop},
  'amount': '1250000.00',
  'method': 'bank_transfer',
  'reference': 'UTR998877665544332211',
  'remarks': 'Part payment against invoice INV-2026-000123',
  'status': status,
  'verified': status == 'verified',
  'verified_at': status == 'verified' ? _now : null,
  'collected_at': _now,
  'recorded_at': _now,
};

Map<String, dynamic> _expense(int id, String status) => {
  'id': id,
  'category': 'travel',
  'amount': '125000.00',
  'expense_date': '2026-11-16',
  'description':
      'Travel from Lucknow to Sonbhadra and back for distributor meeting',
  'has_receipt': true,
  'status': status,
  'review_note': status == 'rejected' ? 'Receipt is not readable' : null,
  'reviewed_at': status == 'submitted' ? null : _now,
  'submitted_at': _now,
};

Map<String, dynamic> _cartLine(int id) => {
  'product_id': id,
  'name': longProduct,
  'sku': 'SLH-GZP-200',
  'unit': 'bottle',
  'qty': 1200,
  'price': '250000.00',
  'tax_rate': '12.00',
  'subtotal': '300000000.00',
  'tax': '36000000.00',
  'total': '336000000.00',
  'available_qty': 0,
  'issue': 'insufficient_stock',
  'discount_percent': '12.50',
};

Map<String, dynamic> _listItem(int id) => {
  'id': id,
  'party_name': longShop,
  'amount': '671975000.00',
  'status': 'out_for_delivery',
};

Object? _bodyFor(http.Request request) {
  final path = request.url.path.replaceFirst('/api/app', '');
  switch (path) {
    case '/dashboard':
      return {
        'data': {
          'date': '2026-11-16',
          'staff': {
            'id': 1,
            'name': 'Rahul Kumar Srivastava',
            'email': 'rahul.srivastava@slhomeopharma.com',
            'role': 'field_sales',
          },
          'distributor': {
            'id': 1,
            'name': 'SL Homoeo Pharma Distributors Pvt Ltd',
            'area': 'Lucknow North',
          },
          'orders_today': {'count': 1234, 'value': '671975000.00'},
          'collections_today': {
            'count': 987,
            'amount': '12500000.00',
            'pending_verification': '9850000.00',
          },
          'expenses_today': {'submitted': '125000.00', 'approved': '98000.00'},
          'shop_visits': {'tracked': true, 'shops_served_today': 128},
          'attendance': {
            'status': 'checked_in',
            'record': _attendanceRecord('2026-11-16', out: false),
            'geofence': {'mode': 'flag'},
          },
          'deliveries': [_listItem(1), _listItem(2)],
          'quick_actions': {
            'new_order': {'enabled': true},
            'collection': {'enabled': true},
            'expense': {'enabled': false, 'reason': 'not_checked_in'},
            'check_in': {'enabled': false, 'reason': 'already_checked_in'},
            'check_out': {'enabled': true},
          },
          'recent_orders': [_listItem(3), _listItem(4), _listItem(5)],
        },
      };
    case '/attendance/today':
      return {
        'data': {
          'date': '2026-11-16',
          'status': 'checked_in',
          'record': _attendanceRecord('2026-11-16', out: false),
        },
      };
    case '/attendance/history':
      return {
        'data': [
          for (var day = 15; day > 5; day--)
            _attendanceRecord('2026-11-${day.toString().padLeft(2, '0')}'),
        ],
        'summary': {
          'present': 22,
          'absent': 3,
          'late': 4,
          'half_days': 1,
          'working_minutes': 13860,
        },
      };
    case '/parties':
      return {
        'data': [
          _party(1, longShop),
          _party(2, 'ABC medical store'),
          _party(3, 'Maa Vaishno Devi Homoeo Clinic & Pharmacy'),
        ],
        'meta': _meta(3),
      };
    case '/products':
      return {
        'data': [
          _product(1, longProduct),
          _product(2, 'Acne Cure Drop 30ml', qty: 125),
          _product(3, 'Spondilex Cure Drop 30ml'),
          _product(4, 'Calendula Cream 25g', qty: 8),
        ],
        'meta': _meta(4),
        'filters': {
          'categories': [
            'Biochemic',
            'Bone & Joint Care',
            'Neck Pain / Cervical Spondylitis',
            "Women's Health",
          ],
        },
      };
    case '/cart':
      return {
        'data': {
          'shop': {'id': 1, 'name': longShop},
          'items': [_cartLine(1), _cartLine(2)],
          'line_count': 2,
          'unit_count': 2400,
          'subtotal': '600000000.00',
          'discount_total': '75000000.00',
          'tax_total': '72000000.00',
          'total': '597000000.00',
          'can_checkout': false,
          'issues': ['Some items are out of stock'],
          'updated_at': _now,
        },
      };
    case '/orders':
      return {
        'data': [
          _order(1, 'pending'),
          _order(2, 'out_for_delivery'),
          _order(3, 'failed'),
        ],
        'meta': _meta(3),
      };
    case '/collections':
      return {
        'data': [
          _collection(1, 'pending_verification'),
          _collection(2, 'verified'),
        ],
        'meta': _meta(2),
      };
    case '/expenses':
      return {
        'data': [
          _expense(1, 'submitted'),
          _expense(2, 'approved'),
          _expense(3, 'rejected'),
        ],
        'meta': _meta(3),
      };
    case '/expense-categories':
      return {
        'data': [
          {
            'code': 'travel',
            'name': 'Travel / Conveyance (Bus, Train, Auto)',
            'receipt_required': true,
            'description_required': true,
            'max_amount': '5000.00',
          },
          {
            'code': 'food',
            'name': 'Food & Daily Allowance',
            'receipt_required': false,
            'description_required': false,
            'max_amount': null,
          },
          {
            'code': 'stay',
            'name': 'Hotel Stay',
            'receipt_required': true,
            'description_required': false,
            'max_amount': '2500.00',
          },
          {
            'code': 'other',
            'name': 'Other / Miscellaneous',
            'receipt_required': false,
            'description_required': true,
            'max_amount': null,
          },
        ],
        'meta': {'max_amount': '10000.00', 'max_age_days': 30},
      };
  }
  if (path.startsWith('/products/')) {
    return {'data': _product(1, longProduct)};
  }
  return null;
}

/// Mock client serving the fixtures above; unknown endpoints return 404.
MockClient fixtureClient() => MockClient((request) async {
  final body = _bodyFor(request);
  if (body == null) {
    return http.Response(jsonEncode({'message': 'Not found'}), 404);
  }
  return http.Response(
    jsonEncode(body),
    200,
    headers: {'content-type': 'application/json; charset=utf-8'},
  );
});
