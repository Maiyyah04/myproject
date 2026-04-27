import 'package:sqflite/sqflite.dart';

import '../datasources/database_service.dart';
import '../datasources/sync_api_service.dart';
import '../models/app_user.dart';

class AuthRepository {
  AuthRepository(this._databaseService, this._syncApiService);

  final DatabaseService _databaseService;
  final SyncApiService _syncApiService;

  Future<AppUser?> login(String pin) async {
    try {
      final remoteUser = await _syncApiService.login(pin);
      if (remoteUser != null) {
        final db = await _databaseService.database;
        await db.insert(
          'users',
          remoteUser.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
        return remoteUser;
      }
    } catch (_) {
      // Fall back to offline login when the backend is unreachable.
    }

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
