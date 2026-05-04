import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/models/app_user.dart';
import '../../../data/repositories/auth_repository.dart';

class AuthState {
  const AuthState({
    this.user,
    this.errorMessage,
    this.loading = false,
  });

  final AppUser? user;
  final String? errorMessage;
  final bool loading;

  bool get isAuthenticated => user != null;

  AuthState copyWith({
    AppUser? user,
    String? errorMessage,
    bool? loading,
    bool clearError = false,
  }) {
    return AuthState(
      user: user ?? this.user,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
      loading: loading ?? this.loading,
    );
  }
}

class AuthController extends StateNotifier<AuthState> {
  AuthController(this._authRepository) : super(const AuthState());

  final AuthRepository _authRepository;

  Future<void> login(String username, String password) async {
    state = state.copyWith(loading: true, clearError: true);
    try {
      final user = await _authRepository.login(username, password);
      if (user == null) {
        state = state.copyWith(loading: false, errorMessage: 'Invalid credentials');
        return;
      }
      state = AuthState(user: user, loading: false);
    } on AuthFailure catch (error) {
      state = state.copyWith(loading: false, errorMessage: error.message);
    } catch (_) {
      state = state.copyWith(
        loading: false,
        errorMessage: 'Unable to contact backend server.',
      );
    }
  }

  void logout() {
    state = const AuthState();
  }
}
