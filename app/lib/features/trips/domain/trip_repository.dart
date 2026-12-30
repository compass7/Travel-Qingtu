import 'package:qingtu_app/features/trips/domain/trip_models.dart';

/// Pure Dart repository interface for trips CRUD, node edits, AI local edit, undo, and export.
abstract interface class TripRepository {
  Future<List<TripSummaryModel>> listTrips();
  Future<TripDetailModel> getTrip(String tripId);
  Future<void> deleteTrip(String tripId);
  Future<TripSummaryModel> restoreTrip(String tripId);

  Future<TripDetailModel> patchNode({
    required String tripId,
    required String nodeId,
    required int version,
    String? startTime,
    int? cost,
    String? note,
    int? replaceWithAlternativeIndex,
  });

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
  });

  Future<TripDetailModel> reorderNodes({
    required String tripId,
    required int dayNum,
    required List<String> nodeIds,
    required int version,
  });

  Future<TripDetailModel> deleteNode({
    required String tripId,
    required String nodeId,
    required int version,
  });

  Future<TripDetailModel> shuffleDay({
    required String tripId,
    required int dayNum,
    required int version,
  });

  Future<AiEditResultModel> aiEdit({
    required String tripId,
    required int dayNum,
    required String instruction,
    required int version,
  });

  Future<TripDetailModel> undoAiEdit({
    required String tripId,
    required String undoToken,
    required int version,
  });

  Future<String> exportTripText(String tripId);
}
