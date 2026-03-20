import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/network/dio_client.dart';
import '../../data/datasources/auth_remote_datasource.dart';
import '../../data/models/user_model.dart';

// État d'authentification
enum AuthStatus { initial, loading, authenticated, unauthenticated, error }

class AuthState {
  final AuthStatus status;
  final UserModel? user;
  final String? errorMessage;

  const AuthState({
    this.status = AuthStatus.initial,
    this.user,
    this.errorMessage,
  });

  AuthState copyWith({
    AuthStatus? status,
    UserModel? user,
    String? errorMessage,
  }) {
    return AuthState(
      status: status ?? this.status,
      user: user ?? this.user,
      errorMessage: errorMessage,
    );
  }
}

class AuthNotifier extends Notifier<AuthState> {
  late final AuthRemoteDatasource _datasource;
  final FlutterSecureStorage _storage = const FlutterSecureStorage();

  @override
  AuthState build() {
    final client = ref.read(dioClientProvider);
    _datasource = AuthRemoteDatasource(client);
    // Vérifier l'auth au démarrage
    Future.microtask(() => checkAuth());
    return const AuthState();
  }

  /// Vérifier si l'utilisateur est déjà connecté
  Future<void> checkAuth() async {
    state = state.copyWith(status: AuthStatus.loading);

    final token = await _storage.read(key: AppConstants.accessTokenKey);
    if (token == null) {
      state = state.copyWith(status: AuthStatus.unauthenticated);
      return;
    }

    try {
      final user = await _datasource.getMe();
      state = state.copyWith(status: AuthStatus.authenticated, user: user);
    } catch (_) {
      await _clearTokens();
      state = state.copyWith(status: AuthStatus.unauthenticated);
    }
  }

  /// Connexion
  Future<void> login(String email, String password) async {
    state = state.copyWith(status: AuthStatus.loading, errorMessage: null);

    try {
      final response = await _datasource.login(email, password);

      // Stocker les tokens
      await _storage.write(
        key: AppConstants.accessTokenKey,
        value: response.access,
      );
      await _storage.write(
        key: AppConstants.refreshTokenKey,
        value: response.refresh,
      );

      // Récupérer le profil
      final user = await _datasource.getMe();

      state = state.copyWith(status: AuthStatus.authenticated, user: user);
    } on ApiException catch (e) {
      state = state.copyWith(
        status: AuthStatus.error,
        errorMessage: e.message,
      );
    } catch (_) {
      state = state.copyWith(
        status: AuthStatus.error,
        errorMessage: 'Une erreur est survenue.',
      );
    }
  }

  /// Inscription patient
  Future<bool> register(Map<String, dynamic> data) async {
    state = state.copyWith(status: AuthStatus.loading, errorMessage: null);

    try {
      await _datasource.register(data);
      state = state.copyWith(status: AuthStatus.unauthenticated);
      return true;
    } on ApiException catch (e) {
      state = state.copyWith(
        status: AuthStatus.error,
        errorMessage: e.message,
      );
      return false;
    }
  }

  /// Déconnexion
  Future<void> logout() async {
    await _clearTokens();
    state = const AuthState(status: AuthStatus.unauthenticated);
  }

  /// Mettre à jour le profil en mémoire
  void updateUser(UserModel user) {
    state = state.copyWith(user: user);
  }

  Future<void> _clearTokens() async {
    await _storage.delete(key: AppConstants.accessTokenKey);
    await _storage.delete(key: AppConstants.refreshTokenKey);
    await _storage.delete(key: AppConstants.userDataKey);
  }
}

// Providers
final authProvider = NotifierProvider<AuthNotifier, AuthState>(
  AuthNotifier.new,
);

/// Provider pour vérifier le rôle courant
final currentUserRoleProvider = Provider<String?>((ref) {
  return ref.watch(authProvider).user?.role;
});
