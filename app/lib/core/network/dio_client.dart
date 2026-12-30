import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qingtu_app/core/storage/token_storage.dart';

/// Base URL configured via `--dart-define=API_BASE_URL=...` (defaults to local FastAPI).
const String kApiBaseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'http://127.0.0.1:8000',
);

final tokenStorageProvider = Provider<TokenStorage>((ref) => TokenStorage());

final dioProvider = Provider<Dio>((ref) {
  final storage = ref.watch(tokenStorageProvider);
  final dio = Dio(
    BaseOptions(
      baseUrl: kApiBaseUrl,
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 45),
      headers: const {'Content-Type': 'application/json'},
    ),
  );

  dio.interceptors.add(
    InterceptorsWrapper(
      onRequest: (options, handler) async {
        final token = await storage.readAccessToken();
        if (token != null && token.isNotEmpty) {
          options.headers['Authorization'] = 'Bearer $token';
        }
        handler.next(options);
      },
      onError: (err, handler) async {
        if (err.response?.statusCode == 401 &&
            !err.requestOptions.path.contains('/v1/auth/')) {
          final refreshed = await _tryRefreshOrRelogin(storage);
          if (refreshed != null) {
            err.requestOptions.headers['Authorization'] = 'Bearer $refreshed';
            try {
              final retryResp = await dio.fetch<dynamic>(err.requestOptions);
              return handler.resolve(retryResp);
            } on DioException catch (retryErr) {
              return handler.next(retryErr);
            }
          }
        }
        handler.next(err);
      },
    ),
  );

  return dio;
});

Future<String?> _tryRefreshOrRelogin(TokenStorage storage) async {
  final authDio = Dio(BaseOptions(baseUrl: kApiBaseUrl));
  try {
    final refreshToken = await storage.readRefreshToken();
    if (refreshToken != null && refreshToken.isNotEmpty) {
      final resp = await authDio.post<Map<String, dynamic>>(
        '/v1/auth/refresh',
        data: {'refresh_token': refreshToken},
      );
      final data = resp.data;
      if (data != null) {
        final access = data['access_token'] as String;
        await storage.saveTokenPair(
          accessToken: access,
          refreshToken: data['refresh_token'] as String,
          userId: data['user_id'] as String,
        );
        return access;
      }
    }
  } on DioException {
    // Fall through to anonymous device registration/login.
  }

  try {
    final deviceId = await storage.getOrCreateDeviceId();
    final resp = await authDio.post<Map<String, dynamic>>(
      '/v1/auth/device',
      data: {'device_id': deviceId},
    );
    final data = resp.data;
    if (data != null) {
      final access = data['access_token'] as String;
      await storage.saveTokenPair(
        accessToken: access,
        refreshToken: data['refresh_token'] as String,
        userId: data['user_id'] as String,
      );
      return access;
    }
  } on DioException {
    return null;
  }
  return null;
}

/// Ensures an authenticated anonymous device session exists before protected API calls.
Future<void> ensureAuthenticated(TokenStorage storage) async {
  final token = await storage.readAccessToken();
  if (token == null || token.isEmpty) {
    await _tryRefreshOrRelogin(storage);
  }
}
