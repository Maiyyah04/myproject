enum UserRole { admin, cashier }

class AppUser {
  const AppUser({
    required this.id,
    required this.name,
    required this.username,
    required this.password,
    required this.role,
    required this.isActive,
    this.lastLoginAt,
  });

  final String id;
  final String name;
  final String username;
  final String password;
  final UserRole role;
  final bool isActive;
  final String? lastLoginAt;

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'id': id,
      'name': name,
      'username': username,
      'password': password,
      'role': role.name,
      'is_active': isActive ? 1 : 0,
      'last_login_at': lastLoginAt ?? '',
    };
  }

  factory AppUser.fromMap(Map<String, dynamic> map) {
    final rawIsActive = map['is_active'];
    return AppUser(
      id: map['id'] as String,
      name: map['name'] as String,
      username: map['username'] as String,
      password: map['password'] as String,
      role: UserRole.values.byName(map['role'] as String),
      isActive: rawIsActive is bool ? rawIsActive : (rawIsActive as int? ?? 0) == 1,
      lastLoginAt: (map['last_login_at'] ?? '').toString().isEmpty
          ? null
          : map['last_login_at'].toString(),
    );
  }
}
