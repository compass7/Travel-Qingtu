import 'package:flutter_test/flutter_test.dart';
import 'package:qingtu_app/core/network/app_error.dart';
import 'package:qingtu_app/features/assistant/domain/intent_models.dart';
import 'package:qingtu_app/features/trips/domain/trip_models.dart';

void main() {
  group('TravelIntent', () {
    test('requires non-empty destination and valid daysCount 1..10', () {
      expect(const TravelIntent().canSubmit, isFalse);
      expect(const TravelIntent(destination: '云南 · 大理', daysCount: 0).canSubmit, isFalse);
      expect(const TravelIntent(destination: '云南 · 大理', daysCount: 4).canSubmit, isTrue);
    });
  });

  group('TripDetailModel', () {
    test('computes category cost breakdown and totalCost accurately', () {
      const detail = TripDetailModel(
        id: 't1',
        destination: '日本 · 冲绳',
        daysCount: 1,
        companions: '情侣双人',
        rhythm: '松弛慢游',
        budget: 2000,
        totalCost: 1500,
        inputSource: 'voice',
        status: 'ready',
        version: 1,
        createdAt: '2026-12-16T00:00:00Z',
        days: [
          TripDayModel(
            id: 'd1',
            dayNum: 1,
            title: '那霸初见',
            nodes: [
              TripNodeModel(
                id: 'n1',
                position: 0,
                startTime: '11:00',
                category: 'food',
                title: '海鲜丼',
                cost: 200,
                verified: false,
                userModified: false,
              ),
              TripNodeModel(
                id: 'n2',
                position: 1,
                startTime: '15:00',
                category: 'stay',
                title: '海景民宿',
                cost: 1300,
                verified: false,
                userModified: false,
              ),
            ],
          ),
        ],
      );

      expect(detail.computedTotalCost, 1500);
      expect(detail.categoryCostBreakdown['food'], 200);
      expect(detail.categoryCostBreakdown['stay'], 1300);
    });
  });

  group('AppErrorCode', () {
    test('maps backend wire codes accurately', () {
      expect(AppErrorCode.fromWire('QUOTA_EXCEEDED'), AppErrorCode.quotaExceeded);
      expect(AppErrorCode.fromWire('VERSION_CONFLICT'), AppErrorCode.versionConflict);
      expect(AppErrorCode.fromWire('ASR_UNAVAILABLE'), AppErrorCode.asrUnavailable);
    });
  });
}
