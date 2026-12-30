import 'package:dio/dio.dart';
import 'package:qingtu_app/core/network/app_error.dart';
import 'package:qingtu_app/features/profile/domain/profile_models.dart';
import 'package:qingtu_app/features/profile/domain/profile_repository.dart';

/// Dio-backed ProfileRepository wired to FastAPI /v1/me/* endpoints.
class ProfileRepositoryImpl implements ProfileRepository {
  ProfileRepositoryImpl(this._dio);

  final Dio _dio;

  @override
  Future<UserTravelPrefs> fetchPreferences() async {
    try {
      final resp = await _dio.get<Map<String, dynamic>>('/v1/me/preferences');
      return UserTravelPrefs.fromWireJson(resp.data);
    } on DioException catch (err) {
      throw AppError.fromDio(err);
    }
  }

  @override
  Future<UserTravelPrefs> savePreferences(UserTravelPrefs prefs) async {
    try {
      final resp = await _dio.put<Map<String, dynamic>>(
        '/v1/me/preferences',
        data: prefs.toWireJson(),
      );
      return UserTravelPrefs.fromWireJson(resp.data);
    } on DioException catch (err) {
      throw AppError.fromDio(err);
    }
  }

  @override
  Future<DailyQuotaSummary> fetchDailyQuota() async {
    try {
      final resp = await _dio.get<Map<String, dynamic>>('/v1/me/quota');
      return DailyQuotaSummary.fromWireJson(resp.data);
    } on DioException catch (err) {
      throw AppError.fromDio(err);
    }
  }

  @override
  Future<List<SavedInspiration>> listInspirations() async {
    try {
      final resp = await _dio.get<Map<String, dynamic>>('/v1/me/inspirations');
      final rawItems = resp.data?['items'] as List<dynamic>? ?? const [];
      return rawItems
          .whereType<Map<String, dynamic>>()
          .map(SavedInspiration.fromWireJson)
          .toList(growable: false);
    } on DioException catch (err) {
      throw AppError.fromDio(err);
    }
  }

  @override
  Future<SavedInspiration> createInspiration(SavedInspiration inspiration) async {
    try {
      final resp = await _dio.post<Map<String, dynamic>>(
        '/v1/me/inspirations',
        data: inspiration.toCreateWireJson(),
      );
      return SavedInspiration.fromWireJson(resp.data ?? const {});
    } on DioException catch (err) {
      throw AppError.fromDio(err);
    }
  }

  @override
  Future<void> deleteInspiration(String id) async {
    try {
      await _dio.delete<void>('/v1/me/inspirations/$id');
    } on DioException catch (err) {
      throw AppError.fromDio(err);
    }
  }

  @override
  Future<List<SavedInspiration>> restoreDefaultInspirations() async {
    try {
      final resp = await _dio.post<Map<String, dynamic>>('/v1/me/inspirations/restore-defaults');
      final rawItems = resp.data?['items'] as List<dynamic>? ?? const [];
      return rawItems
          .whereType<Map<String, dynamic>>()
          .map(SavedInspiration.fromWireJson)
          .toList(growable: false);
    } on DioException catch (err) {
      throw AppError.fromDio(err);
    }
  }
}
