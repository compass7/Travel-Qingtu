import 'package:dio/dio.dart';
import 'package:qingtu_app/core/network/app_error.dart';
import 'package:qingtu_app/core/network/dio_client.dart';
import 'package:qingtu_app/core/storage/token_storage.dart';
import 'package:qingtu_app/features/auth/domain/auth_models.dart';
import 'package:qingtu_app/features/auth/domain/auth_repository.dart';

/// AuthRepository implementation backed by real FastAPI /v1/auth/* and /v1/me endpoints.
class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl({
    required Dio dio,
    required TokenStorage storage,
  })  : _dio = dio,
        _storage = storage;

  final Dio _dio;
  final TokenStorage _storage;

  @override
  Future<AuthSession> restoreSession() async {
    final storedStatus = await _storage.readAuthStatus();
    final status = AuthStatus.fromWire(storedStatus);
    if (status == AuthStatus.unauthenticated) {
      return const AuthSession.unauthenticated();
    }

    final accessToken = await _storage.readAccessToken();
    if (accessToken != null && accessToken.isNotEmpty) {
      try {
        final resp = await _dio.get<Map<String, dynamic>>('/v1/me');
        final data = resp.data;
        final profile = data?['profile'];
        if (profile is Map<String, dynamic>) {
          final authType = profile['auth_type'] as String? ?? 'guest';
          final isPhone = authType == 'phone';
          final userId = profile['id'] as String? ?? await _storage.readUserId();
          final masked = profile['masked_phone'] as String?;
          final nickname = profile['nickname'] as String? ?? (isPhone ? '晴途旅行家' : '晴途游客');
          final avatarPreset = profile['avatar_preset'] as String? ?? 'bird';

          await _storage.saveAuthProfile(
            status: isPhone ? AuthStatus.authenticated.name : AuthStatus.guest.name,
            method: isPhone ? LoginMethod.phone.name : LoginMethod.guest.name,
            maskedAccount: masked,
            nickname: nickname,
            avatarPreset: avatarPreset,
          );

          if (!isPhone) {
            return AuthSession.guest(
              userId: userId,
              nickname: nickname,
              avatarPreset: avatarPreset,
            );
          }
          return AuthSession(
            userId: userId,
            maskedAccount: masked,
            nickname: nickname,
            avatarPreset: avatarPreset,
          );
        }
      } on DioException {
        // Offline or transient network miss: fall back to cached local session.
      }
    }

    final method = LoginMethod.fromWire(await _storage.readAuthMethod());
    final userId = await _storage.readUserId();
    final maskedAccount = await _storage.readMaskedAccount();
    final nickname = await _storage.readNickname();
    final avatarPreset = await _storage.readAvatarPreset();

    if (status == AuthStatus.guest) {
      return AuthSession.guest(
        userId: userId,
        nickname: nickname ?? '晴途游客',
        avatarPreset: avatarPreset ?? 'bird',
      );
    }

    return AuthSession(
      method: method == LoginMethod.none ? LoginMethod.phone : method,
      userId: userId,
      maskedAccount: maskedAccount ?? '138****6620',
      nickname: nickname ?? '晴途旅行家',
      avatarPreset: avatarPreset ?? 'bird',
    );
  }

  @override
  Future<AuthSession> loginAsGuest() async {
    await ensureAuthenticated(_storage);
    final userId = await _storage.readUserId();
    final avatarPreset = await _storage.readAvatarPreset() ?? 'bird';
    await _storage.saveAuthProfile(
      status: AuthStatus.guest.name,
      method: LoginMethod.guest.name,
      nickname: '晴途游客',
      avatarPreset: avatarPreset,
    );
    return AuthSession.guest(userId: userId, avatarPreset: avatarPreset);
  }

  @override
  Future<void> requestSmsCode(String phone) async {
    final trimmed = phone.trim();
    if (!isValidChinaPhone(trimmed)) {
      throw const AppError(
        code: AppErrorCode.validationError,
        message: '请输入正确的 11 位中国大陆手机号',
      );
    }
    try {
      await _dio.post<Map<String, dynamic>>(
        '/v1/auth/sms/send',
        data: {'phone': trimmed},
      );
    } on DioException catch (err) {
      throw AppError.fromDio(err);
    }
  }

  @override
  Future<AuthSession> loginWithPhone({
    required String phone,
    required String code,
  }) async {
    final trimmedPhone = phone.trim();
    final trimmedCode = code.trim();
    if (!isValidChinaPhone(trimmedPhone)) {
      throw const AppError(
        code: AppErrorCode.validationError,
        message: '请输入正确的 11 位中国大陆手机号',
      );
    }
    if (!RegExp(r'^\d{6}$').hasMatch(trimmedCode)) {
      throw const AppError(
        code: AppErrorCode.validationError,
        message: '请输入 6 位数字验证码',
      );
    }

    final deviceId = await _storage.getOrCreateDeviceId();
    try {
      final resp = await _dio.post<Map<String, dynamic>>(
        '/v1/auth/phone',
        data: {
          'phone': trimmedPhone,
          'code': trimmedCode,
          'device_id': deviceId,
          'consent_version': '2026-12',
        },
      );
      final data = resp.data;
      if (data == null) {
        throw const AppError(
          code: AppErrorCode.internalError,
          message: '登录响应异常，请重试',
        );
      }
      final accessToken = data['access_token'] as String;
      final refreshToken = data['refresh_token'] as String;
      final userId = data['user_id'] as String;
      final userObj = data['user'] as Map<String, dynamic>?;
      final masked = userObj?['masked_phone'] as String? ?? maskPhoneNumber(trimmedPhone);
      final nickname = userObj?['nickname'] as String? ?? '晴途旅行家';
      final avatarPreset = userObj?['avatar_preset'] as String? ?? 'bird';

      await _storage.saveTokenPair(
        accessToken: accessToken,
        refreshToken: refreshToken,
        userId: userId,
      );
      await _storage.saveAuthProfile(
        status: AuthStatus.authenticated.name,
        method: LoginMethod.phone.name,
        maskedAccount: masked,
        nickname: nickname,
        avatarPreset: avatarPreset,
      );

      return AuthSession(
        userId: userId,
        maskedAccount: masked,
        nickname: nickname,
        avatarPreset: avatarPreset,
      );
    } on DioException catch (err) {
      throw AppError.fromDio(err);
    }
  }

  @override
  Future<AuthSession> loginWithOAuth(LoginMethod method) async {
    throw const AppError(
      code: AppErrorCode.validationError,
      message: '暂未开放，请先使用手机号登录',
    );
  }

  @override
  Future<AuthSession> updateProfile({
    required String nickname,
    required String avatarPreset,
  }) async {
    final trimmed = nickname.trim();
    if (trimmed.isEmpty) {
      throw const AppError(
        code: AppErrorCode.validationError,
        message: '昵称不能为空',
      );
    }
    try {
      final resp = await _dio.patch<Map<String, dynamic>>(
        '/v1/me',
        data: {
          'nickname': trimmed,
          'avatar_preset': avatarPreset,
        },
      );
      final data = resp.data;
      final resolvedNick = data?['nickname'] as String? ?? trimmed;
      final resolvedAvatar = data?['avatar_preset'] as String? ?? avatarPreset;
      final masked = data?['masked_phone'] as String? ?? await _storage.readMaskedAccount();
      final authType = data?['auth_type'] as String? ?? 'phone';
      final isPhone = authType == 'phone';
      final userId = data?['id'] as String? ?? await _storage.readUserId();

      await _storage.saveAuthProfile(
        status: isPhone ? AuthStatus.authenticated.name : AuthStatus.guest.name,
        method: isPhone ? LoginMethod.phone.name : LoginMethod.guest.name,
        maskedAccount: masked,
        nickname: resolvedNick,
        avatarPreset: resolvedAvatar,
      );

      if (!isPhone) {
        return AuthSession.guest(
          userId: userId,
          nickname: resolvedNick,
          avatarPreset: resolvedAvatar,
        );
      }
      return AuthSession(
        userId: userId,
        maskedAccount: masked,
        nickname: resolvedNick,
        avatarPreset: resolvedAvatar,
      );
    } on DioException catch (err) {
      throw AppError.fromDio(err);
    }
  }

  @override
  Future<void> logout() async {
    final token = await _storage.readAccessToken();
    final refreshToken = await _storage.readRefreshToken();
    if (token != null && token.isNotEmpty) {
      try {
        await _dio.post<void>(
          '/v1/auth/logout',
          data: {
            if (refreshToken != null && refreshToken.isNotEmpty) 'refresh_token': refreshToken,
          },
        );
      } on DioException {
        // Always proceed with local token purge even if server session already expired.
      }
    }
    await _storage.clearAuth();
  }

  @override
  Future<void> deleteAccount() async {
    final token = await _storage.readAccessToken();
    if (token != null && token.isNotEmpty) {
      try {
        await _dio.delete<void>('/v1/me');
      } on DioException catch (err) {
        final mapped = AppError.fromDio(err);
        if (mapped.code != AppErrorCode.unauthorized &&
            mapped.code != AppErrorCode.notFound) {
          throw mapped;
        }
      }
    }
    await _storage.clearAllUserData();
  }
}
