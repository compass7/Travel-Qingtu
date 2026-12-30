import 'package:dio/dio.dart';
import 'package:qingtu_app/core/network/app_error.dart';
import 'package:qingtu_app/features/trips/domain/trip_models.dart';
import 'package:qingtu_app/features/trips/domain/trip_repository.dart';

class TripRepositoryImpl implements TripRepository {
  TripRepositoryImpl(this._dio);

  final Dio _dio;

  @override
  Future<List<TripSummaryModel>> listTrips() async {
    try {
      final resp = await _dio.get<List<dynamic>>('/v1/trips');
      return (resp.data ?? const [])
          .map((e) => TripSummaryModel.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (exc) {
      throw AppError.fromDio(exc);
    }
  }

  @override
  Future<TripDetailModel> getTrip(String tripId) async {
    try {
      final resp = await _dio.get<Map<String, dynamic>>('/v1/trips/$tripId');
      return TripDetailModel.fromJson(resp.data!);
    } on DioException catch (exc) {
      throw AppError.fromDio(exc);
    }
  }

  @override
  Future<void> deleteTrip(String tripId) async {
    try {
      await _dio.delete<void>('/v1/trips/$tripId');
    } on DioException catch (exc) {
      throw AppError.fromDio(exc);
    }
  }

  @override
  Future<TripSummaryModel> restoreTrip(String tripId) async {
    try {
      final resp = await _dio.post<Map<String, dynamic>>('/v1/trips/$tripId/restore');
      return TripSummaryModel.fromJson(resp.data!);
    } on DioException catch (exc) {
      throw AppError.fromDio(exc);
    }
  }

  @override
  Future<TripDetailModel> patchNode({
    required String tripId,
    required String nodeId,
    required int version,
    String? startTime,
    int? cost,
    String? note,
    int? replaceWithAlternativeIndex,
  }) async {
    try {
      final resp = await _dio.patch<Map<String, dynamic>>(
        '/v1/trips/$tripId/nodes/$nodeId',
        options: Options(headers: {'If-Match': '$version'}),
        data: <String, dynamic>{
          'start_time': ?startTime,
          'cost': ?cost,
          'note': ?note,
          'replace_with_alternative_index': ?replaceWithAlternativeIndex,
        },
      );
      return TripDetailModel.fromJson(resp.data!);
    } on DioException catch (exc) {
      throw AppError.fromDio(exc);
    }
  }

  @override
  Future<TripDetailModel> createNode({
    required String tripId,
    required int dayNum,
    required int version,
    required String startTime,
    required String category,
    required String title,
    String? description,
    int? durationMin,
    int cost = 0,
    String? note,
  }) async {
    try {
      final resp = await _dio.post<Map<String, dynamic>>(
        '/v1/trips/$tripId/days/$dayNum/nodes',
        options: Options(headers: {'If-Match': '$version'}),
        data: <String, dynamic>{
          'start_time': startTime,
          'category': category,
          'title': title,
          'description': ?description,
          'duration_min': ?durationMin,
          'cost': cost,
          'note': ?note,
        },
      );
      return TripDetailModel.fromJson(resp.data!);
    } on DioException catch (exc) {
      throw AppError.fromDio(exc);
    }
  }

  @override
  Future<TripDetailModel> reorderNodes({
    required String tripId,
    required int dayNum,
    required List<String> nodeIds,
    required int version,
  }) async {
    try {
      final resp = await _dio.post<Map<String, dynamic>>(
        '/v1/trips/$tripId/days/$dayNum/reorder',
        options: Options(headers: {'If-Match': '$version'}),
        data: <String, dynamic>{'node_ids': nodeIds},
      );
      return TripDetailModel.fromJson(resp.data!);
    } on DioException catch (exc) {
      throw AppError.fromDio(exc);
    }
  }

  @override
  Future<TripDetailModel> deleteNode({
    required String tripId,
    required String nodeId,
    required int version,
  }) async {
    try {
      final resp = await _dio.delete<Map<String, dynamic>>(
        '/v1/trips/$tripId/nodes/$nodeId',
        options: Options(headers: {'If-Match': '$version'}),
      );
      return TripDetailModel.fromJson(resp.data!);
    } on DioException catch (exc) {
      throw AppError.fromDio(exc);
    }
  }

  @override
  Future<TripDetailModel> shuffleDay({
    required String tripId,
    required int dayNum,
    required int version,
  }) async {
    try {
      final resp = await _dio.post<Map<String, dynamic>>(
        '/v1/trips/$tripId/days/$dayNum/shuffle',
        options: Options(headers: {'If-Match': '$version'}),
      );
      return TripDetailModel.fromJson(resp.data!);
    } on DioException catch (exc) {
      throw AppError.fromDio(exc);
    }
  }

  @override
  Future<AiEditResultModel> aiEdit({
    required String tripId,
    required int dayNum,
    required String instruction,
    required int version,
  }) async {
    try {
      final resp = await _dio.post<Map<String, dynamic>>(
        '/v1/trips/$tripId/ai-edit',
        options: Options(headers: {'If-Match': '$version'}),
        data: {'day_num': dayNum, 'instruction': instruction},
      );
      final data = resp.data!;
      return AiEditResultModel(
        version: data['version'] as int,
        undoToken: data['undo_token'] as String,
        day: TripDayModel.fromJson(data['day'] as Map<String, dynamic>),
      );
    } on DioException catch (exc) {
      throw AppError.fromDio(exc);
    }
  }

  @override
  Future<TripDetailModel> undoAiEdit({
    required String tripId,
    required String undoToken,
    required int version,
  }) async {
    try {
      final resp = await _dio.post<Map<String, dynamic>>(
        '/v1/trips/$tripId/undo',
        options: Options(headers: {'If-Match': '$version'}),
        data: {'undo_token': undoToken},
      );
      return TripDetailModel.fromJson(resp.data!);
    } on DioException catch (exc) {
      throw AppError.fromDio(exc);
    }
  }

  @override
  Future<String> exportTripText(String tripId) async {
    try {
      final resp = await _dio.get<String>(
        '/v1/trips/$tripId/export',
        queryParameters: const {'format': 'text'},
        options: Options(responseType: ResponseType.plain),
      );
      return resp.data ?? '';
    } on DioException catch (exc) {
      throw AppError.fromDio(exc);
    }
  }
}
