import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../api/api_client.dart';
import '../api/repository.dart';
import '../api/token_storage.dart';
import '../models/user.dart';

final apiClientProvider = Provider<ApiClient>((ref) => ApiClient());

final repositoryProvider = Provider<Repository>((ref) {
  return Repository(ref.watch(apiClientProvider));
});

enum AuthStatus { unknown, authenticated, unauthenticated }

class AuthState {
  final AuthStatus status;
  final AppUser? user;
  final String? error;

  const AuthState({required this.status, this.user, this.error});

  const AuthState.unknown() : this(status: AuthStatus.unknown);
}

class AuthController extends StateNotifier<AuthState> {
  final Repository repository;
  final TokenStorage tokenStorage;

  AuthController(this.repository, this.tokenStorage) : super(const AuthState.unknown()) {
    _restoreSession();
  }

  Future<void> _restoreSession() async {
    final token = await tokenStorage.readToken();
    if (token == null) {
      state = const AuthState(status: AuthStatus.unauthenticated);
      return;
    }
    try {
      final user = await repository.me();
      state = AuthState(status: AuthStatus.authenticated, user: user);
    } catch (_) {
      await tokenStorage.clearToken();
      state = const AuthState(status: AuthStatus.unauthenticated);
    }
  }

  Future<void> login(String email, String password) async {
    try {
      final (token, user) = await repository.login(email: email, password: password);
      await tokenStorage.saveToken(token);
      state = AuthState(status: AuthStatus.authenticated, user: user);
    } catch (e) {
      state = AuthState(status: AuthStatus.unauthenticated, error: e.toString());
      rethrow;
    }
  }

  Future<void> signup(String email, String password, String name) async {
    try {
      final (token, user) = await repository.signup(email: email, password: password, name: name);
      await tokenStorage.saveToken(token);
      state = AuthState(status: AuthStatus.authenticated, user: user);
    } catch (e) {
      state = AuthState(status: AuthStatus.unauthenticated, error: e.toString());
      rethrow;
    }
  }

  Future<void> logout() async {
    await tokenStorage.clearToken();
    state = const AuthState(status: AuthStatus.unauthenticated);
  }
}

final authControllerProvider = StateNotifierProvider<AuthController, AuthState>((ref) {
  final repository = ref.watch(repositoryProvider);
  final tokenStorage = ref.watch(apiClientProvider).tokenStorage;
  return AuthController(repository, tokenStorage);
});
