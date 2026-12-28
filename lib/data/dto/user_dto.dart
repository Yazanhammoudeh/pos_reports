class PosUser {
  const PosUser({
    required this.id,
    required this.firstName,
    required this.lastName,
    required this.pinCode,
    required this.active,
  });

  final int id;
  final String firstName;
  final String? lastName;
  final String pinCode;
  final bool active;

  String get displayName {
    final last = lastName?.trim() ?? '';
    return last.isEmpty ? firstName : '$firstName $last';
  }

  factory PosUser.fromJson(Map<String, Object?> json) {
    return PosUser(
      // /api/users returns "userId" (and "autoId"), not "id".
      id: _int(json['userId'] ?? json['id']) ?? 0,
      firstName: (json['firstName'] ?? json['first_name'] ?? '').toString(),
      lastName: (json['lastName'] ?? json['last_name'])?.toString(),
      pinCode: (json['pinCode'] ?? json['pin_code'] ?? '').toString(),
      active: json['active'] == 1 || json['active'] == true,
    );
  }

  static int? _int(Object? v) =>
      v is int ? v : int.tryParse(v?.toString() ?? '');
}
