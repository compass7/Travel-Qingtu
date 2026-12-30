import 'package:qingtu_app/core/network/app_error.dart';
import 'package:qingtu_app/core/network/dio_client.dart';
import 'package:qingtu_app/features/trips/data/trip_repository_impl.dart';
import 'package:qingtu_app/features/trips/domain/trip_models.dart';
import 'package:qingtu_app/features/trips/domain/trip_repository.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'trip_providers.g.dart';

@riverpod
TripRepository tripRepository(Ref ref) {
  return TripRepositoryImpl(ref.watch(dioProvider));
}

/// Home screen trip list provider (Screen 02) with soft-delete and restore.
@riverpod
class TripList extends _$TripList {
  @override
  Future<List<TripSummaryModel>> build() async {
    await ensureAuthenticated(ref.read(tokenStorageProvider));
    return await ref.read(tripRepositoryProvider).listTrips();
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => ref.read(tripRepositoryProvider).listTrips());
  }

  Future<void> deleteTrip(String tripId) async {
    final prev = state.value ?? const <TripSummaryModel>[];
    state = AsyncData(prev.where((t) => t.id != tripId).toList());
    try {
      await ref.read(tripRepositoryProvider).deleteTrip(tripId);
    } catch (_) {
      if (ref.mounted) state = AsyncData(prev);
      rethrow;
    }
  }

  Future<void> restoreTrip(String tripId) async {
    final restored = await ref.read(tripRepositoryProvider).restoreTrip(tripId);
    if (!ref.mounted) return;
    final current = state.value ?? const <TripSummaryModel>[];
    state = AsyncData([restored, ...current.where((t) => t.id != restored.id)]);
  }
}

/// Shared trip detail provider for Screen 07 (Detail) & Screen 08 (Route/Budget Overview).
/// Enforces If-Match optimistic concurrency & automatic server refresh on 409 VERSION_CONFLICT.
@riverpod
class TripDetail extends _$TripDetail {
  Future<TripDetailModel> _fetchResolvedTrip() async {
    final repo = ref.read(tripRepositoryProvider);
    if (tripId != 'latest') {
      return await repo.getTrip(tripId);
    }
    final trips = await repo.listTrips();
    if (trips.isEmpty) {
      throw const AppError(
        code: AppErrorCode.notFound,
        message: '还没有已保存的行程，请先在首页或对话页创建一份行程',
      );
    }
    return await repo.getTrip(trips.first.id);
  }

  @override
  Future<TripDetailModel> build(String tripId) async {
    await ensureAuthenticated(ref.read(tokenStorageProvider));
    return await _fetchResolvedTrip();
  }

  Future<void> refresh() async {
    state = await AsyncValue.guard(_fetchResolvedTrip);
  }

  Future<void> swapAlternative({
    required String nodeId,
    required int altIndex,
  }) async {
    final current = state.value;
    if (current == null) return;
    try {
      final updated = await ref.read(tripRepositoryProvider).patchNode(
            tripId: current.id,
            nodeId: nodeId,
            version: current.version,
            replaceWithAlternativeIndex: altIndex,
          );
      if (ref.mounted) state = AsyncData(updated);
    } on AppError catch (err) {
      if (err.isVersionConflict) await refresh();
      rethrow;
    }
  }

  Future<void> updateNodeFields({
    required String nodeId,
    String? startTime,
    int? cost,
    String? note,
  }) async {
    final current = state.value;
    if (current == null) return;
    try {
      final updated = await ref.read(tripRepositoryProvider).patchNode(
            tripId: current.id,
            nodeId: nodeId,
            version: current.version,
            startTime: startTime,
            cost: cost,
            note: note,
          );
      if (ref.mounted) state = AsyncData(updated);
    } on AppError catch (err) {
      if (err.isVersionConflict) await refresh();
      rethrow;
    }
  }

  Future<void> createNode({
    required int dayNum,
    required String startTime,
    required String category,
    required String title,
    String? description,
    int? durationMin,
    int cost = 0,
    String? note,
  }) async {
    final current = state.value;
    if (current == null) return;
    try {
      final updated = await ref.read(tripRepositoryProvider).createNode(
            tripId: current.id,
            dayNum: dayNum,
            version: current.version,
            startTime: startTime,
            category: category,
            title: title,
            description: description,
            durationMin: durationMin,
            cost: cost,
            note: note,
          );
      if (ref.mounted) state = AsyncData(updated);
    } on AppError catch (err) {
      if (err.isVersionConflict) await refresh();
      rethrow;
    }
  }

  Future<void> reorderNodes({
    required int dayNum,
    required List<String> nodeIds,
  }) async {
    final current = state.value;
    if (current == null) return;
    try {
      final updated = await ref.read(tripRepositoryProvider).reorderNodes(
            tripId: current.id,
            dayNum: dayNum,
            nodeIds: nodeIds,
            version: current.version,
          );
      if (ref.mounted) state = AsyncData(updated);
    } on AppError catch (err) {
      if (err.isVersionConflict) await refresh();
      rethrow;
    }
  }

  Future<void> deleteNode(String nodeId) async {
    final current = state.value;
    if (current == null) return;
    try {
      final updated = await ref.read(tripRepositoryProvider).deleteNode(
            tripId: current.id,
            nodeId: nodeId,
            version: current.version,
          );
      if (ref.mounted) state = AsyncData(updated);
    } on AppError catch (err) {
      if (err.isVersionConflict) await refresh();
      rethrow;
    }
  }

  Future<void> shuffleDay(int dayNum) async {
    final current = state.value;
    if (current == null) return;
    try {
      final updated = await ref.read(tripRepositoryProvider).shuffleDay(
            tripId: current.id,
            dayNum: dayNum,
            version: current.version,
          );
      if (ref.mounted) state = AsyncData(updated);
    } on AppError catch (err) {
      if (err.isVersionConflict) await refresh();
      rethrow;
    }
  }

  Future<String?> applyAiEdit({
    required int dayNum,
    required String instruction,
  }) async {
    final current = state.value;
    if (current == null) return null;
    try {
      final res = await ref.read(tripRepositoryProvider).aiEdit(
            tripId: current.id,
            dayNum: dayNum,
            instruction: instruction,
            version: current.version,
          );
      await refresh();
      return res.undoToken;
    } on AppError catch (err) {
      if (err.isVersionConflict) await refresh();
      rethrow;
    }
  }

  Future<void> undoAiEdit(String undoToken) async {
    final current = state.value;
    if (current == null) return;
    final restored = await ref.read(tripRepositoryProvider).undoAiEdit(
          tripId: current.id,
          undoToken: undoToken,
          version: current.version,
        );
    if (ref.mounted) state = AsyncData(restored);
  }
}
