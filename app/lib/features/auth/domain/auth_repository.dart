import 'package:qingtu_app/features/auth/domain/auth_models.dart';

/// Pure domain contract for authentication and account lifecycle operations.
abstract interface class AuthRepository {
  Future<AuthSession> restoreSession();

  Future<AuthSession> loginAsGuest();

  Future<void> requestSmsCode(String phone);

  Future<AuthSession> loginWithPhone({
    required String phone,
    required String code,
  });

  Future<AuthSession> loginWithOAuth(LoginMethod method);

  Future<AuthSession> updateProfile({
    required String nickname,
    required String avatarPreset,
  });

  Future<void> logout();

  Future<void> deleteAccount();
}
