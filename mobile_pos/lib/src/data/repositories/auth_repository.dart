import 'package:sqflite/sqflite.dart';

import '../datasources/database_service.dart';
import '../datasources/sync_api_service.dart';
import '../models/app_user.dart';

class AuthFailure implements Exception {
  const AuthFailure(this.message);

  final String message;

  @override
  String toString() => message;
}

class AuthRepository {
  AuthRepository(this._databaseService, this._syncApiService);

  final DatabaseService _databaseService;
  final SyncApiService _syncApiService;

  Future<AppUser?> login(String username, String password) async {
    final normalizedUsername = username.trim();
    final normalizedPassword = password.trim();
    if (normalizedUsername.isEmpty || normalizedPassword.isEmpty) {
      throw const AuthFailure('Username and password are required.');
    }

    String? backendError;
    try {
      final remoteUser = await _syncApiService.login(
        normalizedUsername,
        normalizedPassword,
      );
      if (remoteUser != null) {
        final db = await _databaseService.database;
        await db.insert(
          'users',
          remoteUser.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
        return remoteUser;
      }
    } catch (error) {
      backendError = error.toString().replaceFirst('Exception: ', '');
      // Fall back to offline login when the backend is unreachable.
    }

    final db = await _databaseService.database;
    final rows = await db.query(
      'users',
      where: 'username = ? AND password = ? AND is_active = 1',
      whereArgs: <Object?>[normalizedUsername, normalizedPassword],
      limit: 1,
    );
    if (rows.isEmpty) {
      if (backendError != null) {
        throw AuthFailure(backendError);
      }
      return null;
    }
    return AppUser.fromMap(Map<String, dynamic>.from(rows.first));
  }
}
