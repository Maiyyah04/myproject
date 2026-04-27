enum UserRole { admin, cashier }

class AppUser {
  const AppUser({
    required this.id,
    required this.name,
    required this.pin,
    required this.role,
    required this.isActive,
  });

  final String id;
  final String name;
  final String pin;
  final UserRole role;
  final bool isActive;

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'id': id,
      'name': name,
      'pin': pin,
      'role': role.name,
      'is_active': isActive ? 1 : 0,
    };
  }

  factory AppUser.fromMap(Map<String, dynamic> map) {
    return AppUser(
      id: map['id'] as String,
      name: map['name'] as String,
      pin: map['pin'] as String,
      role: UserRole.values.byName(map['role'] as String),
      isActive: (map['is_active'] as int? ?? 0) == 1,
    );
  }
}
