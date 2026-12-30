import 'package:dio/dio.dart';
import 'package:qingtu_app/core/network/app_error.dart';
import 'package:qingtu_app/features/assistant/domain/assistant_repository.dart';
import 'package:qingtu_app/features/assistant/domain/intent_models.dart';

class AssistantRepositoryImpl implements AssistantRepository {
  AssistantRepositoryImpl(this._dio);

  final Dio _dio;

  @override
  Future<IntentParseResult> parseIntent({
    required List<ChatTurn> messages,
    required String inputSource,
  }) async {
    try {
      final resp = await _dio.post<Map<String, dynamic>>(
        '/v1/intent/parse',
        data: {
          'messages': messages.map((m) => m.toWire()).toList(),
        },
      );
      final data = resp.data!;
      final rawText = messages.where((m) => m.role == 'user').map((m) => m.content).join(' ');
      return IntentParseResult(
        intent: TravelIntent.fromJson(
          data['intent'] as Map<String, dynamic>,
          inputSource: inputSource,
          rawInput: rawText,
        ),
        missing: (data['missing'] as List<dynamic>? ?? const []).cast<String>(),
        followUp: data['follow_up'] as String?,
      );
    } on DioException catch (exc) {
      throw AppError.fromDio(exc);
    }
  }

  @override
  Future<SubmittedJob> submitGeneration({
    required TravelIntent intent,
    required String idempotencyKey,
  }) async {
    try {
      final resp = await _dio.post<Map<String, dynamic>>(
        '/v1/trips/generate',
        options: Options(headers: {'Idempotency-Key': idempotencyKey}),
        data: intent.toGenerateRequest(),
      );
      final data = resp.data!;
      return SubmittedJob(
        jobId: data['job_id'] as String,
        tripId: data['trip_id'] as String,
      );
    } on DioException catch (exc) {
      throw AppError.fromDio(exc);
    }
  }

  @override
  Future<DestinationCoverPreview> fetchDestinationCover(String destination) async {
    final trimmed = destination.trim();
    if (trimmed.isEmpty) return const DestinationCoverPreview();
    try {
      final resp = await _dio.get<Map<String, dynamic>>(
        '/v1/media/destination',
        queryParameters: {'q': trimmed},
      );
      final data = resp.data;
      if (data == null) return const DestinationCoverPreview();
      return DestinationCoverPreview(
        coverImageUrl: data['cover_image_url'] as String?,
        thumbImageUrl: data['thumb_image_url'] as String?,
        landmarkName: data['landmark_name'] as String?,
        source: data['source'] as String? ?? 'fallback',
      );
    } on DioException {
      return const DestinationCoverPreview();
    }
  }
}
