import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/api/api_client.dart';
import '../../data/local/local_store.dart';
import '../../data/models/kioku.dart';
import '../../data/providers.dart';
import '../../data/repositories/kioku_repository.dart';

enum AuthStatus { unknown, signedOut, signedIn }

class AuthState {
  const AuthState(this.status, [this.user]);

  final AuthStatus status;
  final AppUser? user;
}

class AuthController extends StateNotifier<AuthState> {
  AuthController(this._repo, this._store)
      : super(const AuthState(AuthStatus.unknown)) {
    _sub = _store.onUnauthorized.listen((_) => logout());
  }

  final KiokuRepository _repo;
  final LocalStore _store;
  StreamSubscription<void>? _sub;

  /// Dipanggil dari splash: pulihkan sesi tersimpan.
  Future<void> restore() async {
    final token = await _store.loadToken();
    if (token == null) {
      state = const AuthState(AuthStatus.signedOut);
      return;
    }
    final cached = await _store.loadUser();
    state = AuthState(
      AuthStatus.signedIn,
      cached == null ? null : AppUser.fromJson(cached),
    );
    // Segarkan profil di latar belakang; 401 otomatis memicu logout.
    unawaited(refreshProfile());
  }

  Future<void> refreshProfile() async {
    try {
      final user = await _repo.me();
      if (state.status == AuthStatus.signedIn) {
        state = AuthState(AuthStatus.signedIn, user);
      }
    } on ApiException catch (_) {
      // Offline: tetap pakai profil tersimpan.
    }
  }

  Future<void> login(String email, String password) async {
    final user = await _repo.login(email, password);
    state = AuthState(AuthStatus.signedIn, user);
  }

  Future<void> logout() async {
    await _store.clearSession();
    state = const AuthState(AuthStatus.signedOut);
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}

final authControllerProvider =
    StateNotifierProvider<AuthController, AuthState>((ref) {
  return AuthController(
    ref.watch(kiokuRepositoryProvider),
    ref.watch(localStoreProvider),
  );
});
