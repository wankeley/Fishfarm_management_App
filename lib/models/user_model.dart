class User {
  final String? id;
  final String fullName;
  final String email;
  final String? password;
  final String? phoneNumber;
  final String role;
  final bool active;
  final bool setupComplete;
  final DateTime createdAt;

  User({
    this.id,
    required this.fullName,
    required this.email,
    this.password,
    this.phoneNumber,
    this.role = 'FARMER',
    this.active = true,
    this.setupComplete = false,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'full_name': fullName,
      'email': email,
      'phone_number': phoneNumber,
      'role': role,
      'setup_complete': setupComplete,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory User.fromMap(Map<String, dynamic> map) {
    return User(
      id: map['id']?.toString(),
      fullName: map['full_name'] ?? map['fullName'] ?? '',
      email: map['email'] ?? '',
      password: map['password'],
      phoneNumber: map['phone_number'] ?? map['phoneNumber'],
      role: map['role'] ?? 'FARMER',
      active: map['active'] == true || map['active'] == 1,
      setupComplete: map['setup_complete'] == true || map['setup_complete'] == 1 || map['setupComplete'] == true,
      createdAt: map['created_at'] != null
          ? DateTime.parse(map['created_at'])
          : (map['createdAt'] != null ? DateTime.parse(map['createdAt']) : DateTime.now()),
    );
  }

  factory User.fromJson(Map<String, dynamic> json) => User.fromMap(json);

  User copyWith({
    String? id,
    String? fullName,
    String? email,
    String? password,
    String? phoneNumber,
    String? role,
    bool? active,
    bool? setupComplete,
    DateTime? createdAt,
  }) {
    return User(
      id: id ?? this.id,
      fullName: fullName ?? this.fullName,
      email: email ?? this.email,
      password: password ?? this.password,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      role: role ?? this.role,
      active: active ?? this.active,
      setupComplete: setupComplete ?? this.setupComplete,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
