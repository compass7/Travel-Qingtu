import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qingtu_app/core/network/dio_client.dart';
import 'package:qingtu_app/core/storage/token_storage.dart';
import 'package:qingtu_app/core/theme/qt_theme.dart';
import 'package:qingtu_app/features/auth/presentation/screens/login_screen.dart';
import 'package:qingtu_app/features/onboarding/presentation/screens/splash_screen.dart';
import 'package:qingtu_app/features/onboarding/presentation/screens/welcome_screen.dart';
import 'package:qingtu_app/features/profile/presentation/screens/profile_screen.dart';
import 'package:qingtu_app/features/trips/domain/trip_models.dart';
import 'package:qingtu_app/features/trips/domain/trip_repository.dart';
import 'package:qingtu_app/features/trips/presentation/providers/trip_providers.dart';
import 'package:qingtu_app/features/trips/presentation/screens/home_screen.dart';
import 'package:qingtu_app/features/trips/presentation/screens/trip_detail_screen.dart';
import 'package:qingtu_app/features/trips/presentation/screens/trip_overview_screen.dart';

class _MockTripRepository extends Mock implements TripRepository {}

class _MockTokenStorage extends Mock implements TokenStorage {}

TripDetailModel _goldenTrip() => const TripDetailModel(
      id: 'trip-golden',
      destination: '云南 · 大理',
      daysCount: 3,
      companions: '情侣双人',
      rhythm: '松弛慢游',
      budget: 5000,
      totalCost: 2760,
      inputSource: 'voice',
      tagline: '苍山洱海与海景手冲的慢节奏假期',
      status: 'ready',
      version: 1,
      createdAt: '2026-12-17T00:00:00Z',
      days: [
        TripDayModel(
          id: 'd1',
          dayNum: 1,
          title: '洱海生态廊道与日落',
          paceNote: '10:30 出发，动线顺路',
          distanceNote: '全程 8.2 km · 沿岸单向顺路',
          nodes: [
            TripNodeModel(
              id: 'n1',
              position: 0,
              startTime: '10:30',
              category: 'sight',
              title: '洱海生态廊道骑行',
              description: '沿湖轻骑，视野极佳',
              cost: 60,
              transitToNext: '骑行 15 分钟',
              lat: 25.7024,
              lng: 100.1846,
              verified: true,
              userModified: false,
              alternatives: [
                NodeAlternativeModel(title: '龙龛码头看日出', category: 'sight', cost: 0),
              ],
            ),
            TripNodeModel(
              id: 'n2',
              position: 1,
              startTime: '12:30',
              category: 'food',
              title: '喜洲古镇白族菜',
              description: '本地口碑酸辣鱼与破酥粑粑',
              cost: 180,
              lat: 25.8501,
              lng: 100.1322,
              verified: true,
              userModified: false,
            ),
            TripNodeModel(
              id: 'n3',
              position: 2,
              startTime: '15:30',
              category: 'stay',
              title: '双廊海景设计民宿',
              cost: 880,
              lat: 25.9102,
              lng: 100.1955,
              verified: false,
              userModified: false,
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
    when(() => mockStorage.readAccessToken()).thenAnswer((_) async => 'jwt');
    when(() => mockRepo.listTrips()).thenAnswer((_) async => [_goldenTrip()]);
    when(() => mockRepo.getTrip('trip-golden')).thenAnswer((_) async => _goldenTrip());
  });

  Future<void> pumpMobileGolden(
    WidgetTester tester,
    Widget screen,
    String goldenFile, {
    bool settle = true,
  }) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          tokenStorageProvider.overrideWithValue(mockStorage),
          tripRepositoryProvider.overrideWithValue(mockRepo),
        ],
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: buildQtLightTheme(),
          home: screen,
        ),
      ),
    );
    if (settle) {
      await tester.pumpAndSettle();
    } else {
      await tester.pump(const Duration(milliseconds: 300));
    }

    await expectLater(find.byType(MaterialApp), matchesGoldenFile(goldenFile));
  }

  testWidgets('Golden 00 Splash', (tester) async {
    await pumpMobileGolden(
      tester,
      const SplashScreen(disableAutoNavigate: true),
      'baselines/00_splash.png',
      settle: false,
    );
  });

  testWidgets('Golden 01 Login', (tester) async {
    await pumpMobileGolden(
      tester,
      const LoginScreen(),
      'baselines/01_login.png',
    );
  });

  testWidgets('Golden 01 Welcome', (tester) async {
    await pumpMobileGolden(
      tester,
      const WelcomeScreen(),
      'baselines/01_welcome.png',
      settle: false,
    );
  });

  testWidgets('Golden 02 Home List', (tester) async {
    await pumpMobileGolden(
      tester,
      const HomeScreen(),
      'baselines/02_home_list.png',
    );
  });

  testWidgets('Golden 07 Trip Detail', (tester) async {
    await pumpMobileGolden(
      tester,
      const TripDetailScreen(tripId: 'trip-golden'),
      'baselines/07_trip_detail.png',
    );
  });

  testWidgets('Golden 08 Trip Overview', (tester) async {
    await pumpMobileGolden(
      tester,
      const TripOverviewScreen(tripId: 'trip-golden'),
      'baselines/08_trip_overview.png',
    );
  });

  testWidgets('Golden 09 Profile', (tester) async {
    await pumpMobileGolden(
      tester,
      const ProfileScreen(),
      'baselines/09_profile.png',
    );
  });
}
