import 'package:qingtu_app/features/assistant/domain/intent_models.dart';

class DestinationCoverPreview {
  const DestinationCoverPreview({
    this.coverImageUrl,
    this.thumbImageUrl,
    this.landmarkName,
    this.source = 'fallback',
  });

  final String? coverImageUrl;
  final String? thumbImageUrl;
  final String? landmarkName;
  final String source;

  bool get hasPhoto =>
      (coverImageUrl != null && coverImageUrl!.trim().isNotEmpty) ||
      (thumbImageUrl != null && thumbImageUrl!.trim().isNotEmpty);
}

/// Pure Dart repository contract for intent parsing, cover preview, and generation submission.
abstract interface class AssistantRepository {
  Future<IntentParseResult> parseIntent({
    required List<ChatTurn> messages,
    required String inputSource,
  });

  Future<SubmittedJob> submitGeneration({
    required TravelIntent intent,
    required String idempotencyKey,
  });

  Future<DestinationCoverPreview> fetchDestinationCover(String destination);
}
