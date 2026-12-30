import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qingtu_app/core/network/app_error.dart';
import 'package:qingtu_app/core/network/dio_client.dart';
import 'package:qingtu_app/core/storage/token_storage.dart';
import 'package:qingtu_app/features/trips/domain/trip_models.dart';
import 'package:qingtu_app/features/trips/domain/trip_repository.dart';
import 'package:qingtu_app/features/trips/presentation/providers/trip_providers.dart';

class _MockTripRepository extends Mock implements TripRepository {}

class _MockTokenStorage extends Mock implements TokenStorage {}

TripSummaryModel _sampleSummary(String id, String dest) => TripSummaryModel(
      id: id,
      destination: dest,
      daysCount: 3,
      companions: '情侣双人',
      rhythm: '松弛慢游',
      budget: 5000,
      totalCost: 2760,
      inputSource: 'text',
      status: 'ready',
      version: 1,
      createdAt: '2026-12-17T00:00:00Z',
    );

TripDetailModel _sampleDetail({required int version}) => TripDetailModel(
      id: 'trip-1',
      destination: '云南 · 大理',
      daysCount: 1,
      companions: '情侣双人',
      rhythm: '松弛慢游',
      budget: 5000,
      totalCost: 180,
      inputSource: 'voice',
      status: 'ready',
      version: version,
      createdAt: '2026-12-17T00:00:00Z',
      days: const [
        TripDayModel(
          id: 'day-1',
          dayNum: 1,
          title: '洱海慢游',
          nodes: [
            TripNodeModel(
              id: 'node-1',
              position: 0,
              startTime: '10:30',
              category: 'sight',
              title: '洱海生态廊道',
              cost: 180,
              verified: true,
              userModified: false,
              alternatives: [
                NodeAlternativeModel(
                  title: '喜洲古镇',
                  category: 'sight',
                  cost: 100,
                ),
              ],
            ),
          ],
        ),
      ],
    );

void main() {
  late _MockTripRepository mockRepo;
  late _MockTokenStorage mockStorage;

  setUp(() {
    mockRepo = _MockTripRepository();
    mockStorage = _MockTokenStorage();
    when(() => mockStorage.readAccessToken()).thenAnswer((_) async => 'valid-jwt');
  });

  group('TripList optimistic delete & rollback', () {
    test('rolls back trip list when deleteTrip API fails', () async {
      final t1 = _sampleSummary('t1', '云南 · 大理');
      final t2 = _sampleSummary('t2', '日本 · 冲绳');
      when(() => mockRepo.listTrips()).thenAnswer((_) async => [t1, t2]);
      when(() => mockRepo.deleteTrip('t1')).thenThrow(
        const AppError(code: AppErrorCode.networkError, message: '网络断开'),
      );

      final container = ProviderContainer(
        overrides: [
          tokenStorageProvider.overrideWithValue(mockStorage),
          tripRepositoryProvider.overrideWithValue(mockRepo),
        ],
      );
      addTearDown(container.dispose);

      final loaded = await container.read(tripListProvider.future);
      expect(loaded.length, 2);

      await expectLater(
        container.read(tripListProvider.notifier).deleteTrip('t1'),
        throwsA(isA<AppError>()),
      );

      // Rolled back cleanly to original 2 trips
      expect(container.read(tripListProvider).value?.length, 2);
    });

    test('restores soft-deleted trip back to top of list', () async {
      final t1 = _sampleSummary('t1', '云南 · 大理');
      when(() => mockRepo.listTrips()).thenAnswer((_) async => [t1]);
      when(() => mockRepo.deleteTrip('t1')).thenAnswer((_) async {});
      when(() => mockRepo.restoreTrip('t1')).thenAnswer((_) async => t1);

      final container = ProviderContainer(
        overrides: [
          tokenStorageProvider.overrideWithValue(mockStorage),
          tripRepositoryProvider.overrideWithValue(mockRepo),
        ],
      );
      addTearDown(container.dispose);

      await container.read(tripListProvider.future);
      await container.read(tripListProvider.notifier).deleteTrip('t1');
      expect(container.read(tripListProvider).value, isEmpty);

      await container.read(tripListProvider.notifier).restoreTrip('t1');
      expect(container.read(tripListProvider).value?.length, 1);
    });
  });

  group('TripDetail concurrency & AI edit', () {
    test('refreshes from server automatically on 409 VERSION_CONFLICT', () async {
      var getCalls = 0;
      when(() => mockRepo.getTrip('trip-1')).thenAnswer((_) async {
        getCalls += 1;
        return _sampleDetail(version: getCalls == 1 ? 1 : 2);
      });
      when(
        () => mockRepo.patchNode(
          tripId: 'trip-1',
          nodeId: 'node-1',
          version: 1,
          replaceWithAlternativeIndex: 0,
        ),
      ).thenThrow(
        const AppError(
          code: AppErrorCode.versionConflict,
          message: '版本冲突',
          statusCode: 409,
        ),
      );

      final container = ProviderContainer(
        overrides: [
          tokenStorageProvider.overrideWithValue(mockStorage),
          tripRepositoryProvider.overrideWithValue(mockRepo),
        ],
      );
      addTearDown(container.dispose);

      final initial = await container.read(tripDetailProvider('trip-1').future);
      expect(initial.version, 1);

      await expectLater(
        container
            .read(tripDetailProvider('trip-1').notifier)
            .swapAlternative(nodeId: 'node-1', altIndex: 0),
        throwsA(isA<AppError>()),
      );

      expect(getCalls, 2);
      expect(container.read(tripDetailProvider('trip-1')).value?.version, 2);
    });
  });
}
