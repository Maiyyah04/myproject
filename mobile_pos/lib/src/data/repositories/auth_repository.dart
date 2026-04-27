import '../datasources/database_service.dart';
import '../models/app_user.dart';

class AuthRepository {
  AuthRepository(this._databaseService);

  final DatabaseService _databaseService;

  Future<AppUser?> login(String pin) async {
    final db = await _databaseService.database;
    final rows = await db.query(
      'users',
      where: 'pin = ? AND is_active = 1',
      whereArgs: <Object?>[pin],
      limit: 1,
    );
    if (rows.isEmpty) {
      return null;
    }
    return AppUser.fromMap(Map<String, dynamic>.from(rows.first));
  }
}
