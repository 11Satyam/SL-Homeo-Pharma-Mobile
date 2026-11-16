class LoginResponse {
  const LoginResponse({
    required this.token,
    required this.tokenType,
    required this.expiresAt,
    required this.user,
    required this.distributor,
    required this.permissions,
    required this.config,
  });

  final String token;
  final String tokenType;
  final DateTime? expiresAt;
  final LoginUser user;
  final LoginDistributor? distributor;
  final List<String> permissions;
  final LoginConfig? config;

  factory LoginResponse.fromJson(Map<String, dynamic> json) {
    final userJson = json['user'];
    if (userJson is! Map<String, dynamic>) {
      throw const FormatException('Login response is missing user details.');
    }

    final token = json['token'];
    final tokenType = json['token_type'];
    if (token is! String || token.isEmpty || tokenType is! String) {
      throw const FormatException('Login response is missing token details.');
    }

    return LoginResponse(
      token: token,
      tokenType: tokenType,
      expiresAt: json['expires_at'] is String
          ? DateTime.tryParse(json['expires_at'] as String)
          : null,
      user: LoginUser.fromJson(userJson),
      distributor: json['distributor'] is Map<String, dynamic>
          ? LoginDistributor.fromJson(
              json['distributor'] as Map<String, dynamic>,
            )
          : null,
      permissions: (json['permissions'] as List<dynamic>? ?? const [])
          .whereType<String>()
          .toList(growable: false),
      config: json['config'] is Map<String, dynamic>
          ? LoginConfig.fromJson(json['config'] as Map<String, dynamic>)
          : null,
    );
  }
}

class LoginUser {
  const LoginUser({
    required this.id,
    required this.name,
    required this.email,
    required this.mobile,
    required this.role,
    required this.status,
  });

  final int id;
  final String name;
  final String email;
  final String mobile;
  final String role;
  final String status;

  factory LoginUser.fromJson(Map<String, dynamic> json) => LoginUser(
    id: json['id'] as int,
    name: json['name'] as String,
    email: json['email'] as String,
    mobile: json['mobile'] as String,
    role: json['role'] as String,
    status: json['status'] as String,
  );
}

class LoginDistributor {
  const LoginDistributor({
    required this.id,
    required this.name,
    required this.area,
    required this.phone,
    required this.status,
  });

  final int id;
  final String name;
  final String area;
  final String phone;
  final String status;

  factory LoginDistributor.fromJson(Map<String, dynamic> json) =>
      LoginDistributor(
        id: json['id'] as int,
        name: json['name'] as String,
        area: json['area'] as String,
        phone: json['phone'] as String,
        status: json['status'] as String,
      );
}

class LoginConfig {
  const LoginConfig({
    required this.timezone,
    required this.paymentMethods,
    required this.referenceRequiredMethods,
    required this.expenseCategories,
    required this.requireCheckIn,
    required this.geofence,
  });

  final String timezone;
  final List<String> paymentMethods;
  final List<String> referenceRequiredMethods;
  final List<String> expenseCategories;
  final bool requireCheckIn;
  final LoginGeofence? geofence;

  factory LoginConfig.fromJson(Map<String, dynamic> json) => LoginConfig(
    timezone: json['timezone'] as String? ?? 'UTC',
    paymentMethods: _stringList(json['payment_methods']),
    referenceRequiredMethods: _stringList(json['reference_required_methods']),
    expenseCategories: _stringList(json['expense_categories']),
    requireCheckIn: json['require_check_in'] as bool? ?? false,
    geofence: json['geofence'] is Map<String, dynamic>
        ? LoginGeofence.fromJson(json['geofence'] as Map<String, dynamic>)
        : null,
  );
}

class LoginGeofence {
  const LoginGeofence({required this.configured, required this.mode});

  final bool configured;
  final String mode;

  factory LoginGeofence.fromJson(Map<String, dynamic> json) => LoginGeofence(
    configured: json['configured'] as bool? ?? false,
    mode: json['mode'] as String? ?? 'flag',
  );
}

List<String> _stringList(dynamic value) => (value as List<dynamic>? ?? const [])
    .whereType<String>()
    .toList(growable: false);
