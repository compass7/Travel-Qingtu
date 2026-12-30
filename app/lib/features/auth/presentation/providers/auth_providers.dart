import 'package:qingtu_app/core/network/dio_client.dart';
import 'package:qingtu_app/features/auth/data/auth_repository_impl.dart';
import 'package:qingtu_app/features/auth/domain/auth_models.dart';
import 'package:qingtu_app/features/auth/domain/auth_repository.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'auth_providers.g.dart';

@riverpod
AuthRepository authRepository(Ref ref) {
  return AuthRepositoryImpl(
    dio: ref.watch(dioProvider),
    storage: ref.watch(tokenStorageProvider),
  );
}

/// Shared authentication & user identity state across Splash, Login, and Profile.
@Riverpod(keepAlive: true)
class AuthController extends _$AuthController {
  @override
  AuthSession build() => const AuthSession();

  Future<AuthSession> hydrateSession() async {
    final restored = await ref.read(authRepositoryProvider).restoreSession();
    if (!ref.mounted) return restored;
    state = restored;
    return restored;
  }

  Future<void> requestSmsCode(String phone) {
    return ref.read(authRepositoryProvider).requestSmsCode(phone);
  }

  Future<AuthSession> loginAsGuest() async {
    final session = await ref.read(authRepositoryProvider).loginAsGuest();
    if (!ref.mounted) return session;
    state = session;
    return session;
  }

  Future<AuthSession> loginWithPhone({
    required String phone,
    required String code,
  }) async {
    final session = await ref
        .read(authRepositoryProvider)
        .loginWithPhone(phone: phone, code: code);
    if (!ref.mounted) return session;
    state = session;
    return session;
  }

  Future<AuthSession> loginWithOAuth(LoginMethod method) async {
    final session = await ref.read(authRepositoryProvider).loginWithOAuth(method);
    if (!ref.mounted) return session;
    state = session;
    return session;
  }

  Future<AuthSession> updateProfile({
    required String nickname,
    required String avatarPreset,
  }) async {
    final updated = await ref
        .read(authRepositoryProvider)
        .updateProfile(nickname: nickname, avatarPreset: avatarPreset);
    if (!ref.mounted) return updated;
    state = updated;
    return updated;
  }

  Future<void> logout() async {
    await ref.read(authRepositoryProvider).logout();
    if (!ref.mounted) return;
    state = const AuthSession.unauthenticated();
  }

  Future<void> deleteAccount() async {
    await ref.read(authRepositoryProvider).deleteAccount();
    if (!ref.mounted) return;
    state = const AuthSession.unauthenticated();
  }
}
