class Party {
  const Party({
    required this.id,
    required this.name,
    required this.owner,
    required this.phone,
    required this.area,
    required this.address,
    required this.creditLimit,
    required this.paymentTermsDays,
  });

  final int id;
  final String name;
  final String owner;
  final String phone;
  final String area;
  final String address;
  final double creditLimit;
  final int paymentTermsDays;

  factory Party.fromJson(Map<String, dynamic> json) => Party(
    id: _toInt(json['id']),
    name: json['name'] as String? ?? '',
    owner: json['owner'] as String? ?? '',
    phone: json['phone'] as String? ?? '',
    area: json['area'] as String? ?? '',
    address: json['address'] as String? ?? '',
    creditLimit: _toDouble(json['credit_limit']),
    paymentTermsDays: _toInt(json['payment_terms_days']),
  );

  @override
  bool operator ==(Object other) => other is Party && other.id == id;

  @override
  int get hashCode => id.hashCode;
}

class PartyListResult {
  const PartyListResult({
    required this.parties,
    required this.currentPage,
    required this.lastPage,
    required this.total,
  });

  final List<Party> parties;
  final int currentPage;
  final int lastPage;
  final int total;

  bool get hasMore => currentPage < lastPage;

  factory PartyListResult.fromJson(Map<String, dynamic> json) {
    final meta = json['meta'] is Map<String, dynamic>
        ? json['meta'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final parties = (json['data'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(Party.fromJson)
        .toList(growable: false);

    return PartyListResult(
      parties: parties,
      currentPage: _toInt(meta['current_page'], fallback: 1),
      lastPage: _toInt(meta['last_page'], fallback: 1),
      total: _toInt(meta['total'], fallback: parties.length),
    );
  }
}

int _toInt(dynamic value, {int fallback = 0}) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value) ?? fallback;
  return fallback;
}

double _toDouble(dynamic value) {
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value) ?? 0;
  return 0;
}
