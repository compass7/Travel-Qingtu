import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qingtu_app/core/network/dio_client.dart';
import 'package:qingtu_app/core/storage/token_storage.dart';
import 'package:qingtu_app/core/theme/qt_theme.dart';
import 'package:qingtu_app/features/assistant/domain/intent_models.dart';
import 'package:qingtu_app/features/assistant/presentation/providers/assistant_providers.dart';
import 'package:qingtu_app/features/assistant/presentation/screens/chat_screen.dart';
import 'package:qingtu_app/features/assistant/presentation/screens/confirm_screen.dart';
import 'package:qingtu_app/features/assistant/presentation/screens/voice_screen.dart';
import 'package:qingtu_app/features/auth/domain/auth_models.dart';
import 'package:qingtu_app/features/auth/domain/auth_repository.dart';
import 'package:qingtu_app/features/auth/presentation/providers/auth_providers.dart';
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

class _MockAuthRepository extends Mock implements AuthRepository {}

TripDetailModel _fixtureDetail() => const TripDetailModel(
      id: 'trip-demo',
      destination: '云南 · 大理',
      daysCount: 2,
      companions: '情侣双人',
      rhythm: '松弛慢游',
      budget: 5000,
      totalCost: 1120,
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
        TripDayModel(
          id: 'd2',
          dayNum: 2,
          title: '古城咖啡与手工艺慢游',
          nodes: [
            TripNodeModel(
              id: 'n4',
              position: 0,
              startTime: '11:00',
              category: 'food',
              title: '床单厂独立咖啡馆',
              cost: 80,
              verified: true,
              userModified: false,
            ),
          ],
        ),
      ],
    );

Widget _wrapWithApp(
  Widget child, {
  List<dynamic> overrides = const [],
  double textScale = 1.0,
}) {
  return ProviderScope(
    overrides: overrides.cast(),
    child: MaterialApp(
      theme: buildQtLightTheme(),
      builder: (context, widget) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: TextScaler.linear(textScale),
        ),
        child: widget!,
      ),
      home: child,
    ),
  );
}

void main() {
  late _MockTripRepository mockRepo;
  late _MockTokenStorage mockStorage;

  setUp(() {
    mockRepo = _MockTripRepository();
    mockStorage = _MockTokenStorage();
    when(() => mockStorage.readAccessToken()).thenAnswer((_) async => 'jwt');
  });

  testWidgets('01 WelcomeScreen renders brand, dual entry, and sample prompts without overflow',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(412, 915));
    await tester.pumpWidget(_wrapWithApp(const WelcomeScreen(), textScale: 1.25));
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('晴途 · 自由飞翔'), findsOneWidget);
    expect(find.text('语音定制'), findsOneWidget);
    expect(find.text('文字对话'), findsOneWidget);
    expect(find.text('“下个月去冲绳 4 天，预算 8000，不想早起”'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('02 HomeScreen renders empty state', (tester) async {
    await tester.binding.setSurfaceSize(const Size(412, 915));
    when(() => mockRepo.listTrips()).thenAnswer((_) async => const []);

    await tester.pumpWidget(
      _wrapWithApp(
        const HomeScreen(),
        overrides: [
          tokenStorageProvider.overrideWithValue(mockStorage),
          tripRepositoryProvider.overrideWithValue(mockRepo),
        ],
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('还没有定制过行程'), findsOneWidget);
    expect(find.text('语音定制第一份行程'), findsOneWidget);
  });

  testWidgets('02 HomeScreen renders populated trip list state', (tester) async {
    await tester.binding.setSurfaceSize(const Size(412, 915));
    when(() => mockRepo.listTrips()).thenAnswer((_) async => [_fixtureDetail()]);

    await tester.pumpWidget(
      _wrapWithApp(
        const HomeScreen(),
        overrides: [
          tokenStorageProvider.overrideWithValue(mockStorage),
          tripRepositoryProvider.overrideWithValue(mockRepo),
        ],
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('云南 · 大理'), findsOneWidget);
    expect(find.text('预算 ¥5,000'), findsOneWidget);
    expect(find.text('1 份计划'), findsOneWidget);
    expect(find.text('行程'), findsOneWidget);
    expect(find.text('AI 定制'), findsOneWidget);
    expect(find.text('我的'), findsOneWidget);

    // Tapping center AI orb opens the launcher sheet
    await tester.tap(find.bySemanticsLabel('AI 定制行程'));
    await tester.pumpAndSettle();
    expect(find.text('晴羽 AI · 开始新行程'), findsOneWidget);
    expect(find.text('语音直说'), findsOneWidget);
    expect(find.text('文字对话'), findsOneWidget);
  });

  testWidgets('03 ChatScreen & 04 VoiceScreen render cleanly with controls', (tester) async {
    await tester.binding.setSurfaceSize(const Size(412, 915));
    await tester.pumpWidget(_wrapWithApp(const ChatScreen()));
    await tester.pumpAndSettle();
    expect(find.text('AI 文字定制'), findsOneWidget);
    expect(find.text('预算改到 ¥6,000'), findsOneWidget);

    await tester.pumpWidget(_wrapWithApp(const VoiceScreen()));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('AI 语音定制'), findsOneWidget);
    expect(find.text('切到文字'), findsOneWidget);
    expect(find.text('试说：冲绳 4天海岛慢游'), findsOneWidget);
  });

  testWidgets('05 ConfirmScreen hydrates fields from keepAlive DraftIntent', (tester) async {
    await tester.binding.setSurfaceSize(const Size(412, 915));
    final container = ProviderContainer();
    addTearDown(container.dispose);
    container.read(draftIntentProvider.notifier).applyIntent(
          const TravelIntent(
            destination: '云南 · 大理',
            daysCount: 4,
            budget: 6000,
            companions: '独自出发',
            rhythm: '松弛慢游',
            rawInput: '一个人去大理玩4天，预算6000',
          ),
        );

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: buildQtLightTheme(),
          home: const ConfirmScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('云南 · 大理'), findsWidgets);
    expect(find.text('4 天'), findsOneWidget);
    expect(find.text('¥6,000'), findsOneWidget);
    expect(find.text('独自出发'), findsOneWidget);
  });

  testWidgets('07 TripDetailScreen switches days, opens node edit sheet, and has zero overflow',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(412, 915));
    when(() => mockRepo.getTrip('trip-demo')).thenAnswer((_) async => _fixtureDetail());

    await tester.pumpWidget(
      _wrapWithApp(
        const TripDetailScreen(tripId: 'trip-demo'),
        overrides: [
          tokenStorageProvider.overrideWithValue(mockStorage),
          tripRepositoryProvider.overrideWithValue(mockRepo),
        ],
        textScale: 1.2,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('专属行程详情'), findsOneWidget);
    expect(find.text('洱海生态廊道骑行'), findsOneWidget);
    expect(find.text('10:30 出发，动线顺路'), findsOneWidget);
    expect(find.bySemanticsLabel('返回我的行程'), findsOneWidget);
    expect(find.bySemanticsLabel('收藏到我的灵感'), findsOneWidget);

    // Tap bookmark button to save trip into inspirations
    await tester.tap(find.bySemanticsLabel('收藏到我的灵感'));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('取消收藏该行程'), findsOneWidget);

    // Open node edit sheet via 微调 button
    await tester.tap(find.text('微调').first);
    await tester.pumpAndSettle();
    expect(find.text('微调行程节点'), findsOneWidget);
    expect(find.text('AI 推荐同顺路备选'), findsOneWidget);
    expect(find.text('龙龛码头看日出'), findsOneWidget);
    Navigator.of(tester.element(find.text('微调行程节点'))).pop();
    await tester.pumpAndSettle();

    // Switch to Day 2
    await tester.tap(find.text('DAY 2'));
    await tester.pumpAndSettle();
    expect(find.text('床单厂独立咖啡馆'), findsOneWidget);
    expect(find.textContaining('1 个精选点位'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('08 TripOverviewScreen renders CustomPainter schematic, donut chart, and budget surplus',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(412, 915));
    when(() => mockRepo.getTrip('trip-demo')).thenAnswer((_) async => _fixtureDetail());

    await tester.pumpWidget(
      _wrapWithApp(
        const TripOverviewScreen(tripId: 'trip-demo'),
        overrides: [
          tokenStorageProvider.overrideWithValue(mockStorage),
          tripRepositoryProvider.overrideWithValue(mockRepo),
        ],
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('路线与预算总览'), findsOneWidget);
    expect(find.text('AI 预算拆解'), findsOneWidget);
    expect(find.textContaining('3,800', findRichText: true), findsOneWidget);
    expect(find.text('导出完整行程'), findsOneWidget);
    expect(find.text('分享'), findsOneWidget);
    expect(find.byType(CustomPaint), findsWidgets);

    // Open social share sheet (WeChat / Moments / Xiaohongshu / Save Poster)
    await tester.tap(find.text('分享'));
    await tester.pumpAndSettle();
    expect(find.text('分享专属行程'), findsOneWidget);
    expect(find.text('微信好友'), findsOneWidget);
    expect(find.text('朋友圈'), findsOneWidget);
    expect(find.text('小红书'), findsWidgets);
    expect(find.text('保存长图'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('09 ProfileScreen renders stats, interactive preferences, inspirations, and 3-Tab bar',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(412, 915));
    when(() => mockRepo.listTrips()).thenAnswer((_) async => [_fixtureDetail()]);

    await tester.pumpWidget(
      _wrapWithApp(
        const ProfileScreen(),
        overrides: [
          tokenStorageProvider.overrideWithValue(mockStorage),
          tripRepositoryProvider.overrideWithValue(mockRepo),
        ],
        textScale: 1.2,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('晴途旅行家'), findsOneWidget);
    expect(find.text('我的常驻出行偏好'), findsOneWidget);
    expect(find.text('收藏的灵感路线'), findsOneWidget);
    expect(find.text('日本 · 冲绳'), findsOneWidget);
    expect(find.text('2天'), findsOneWidget);
    expect(find.text('行程'), findsOneWidget);
    expect(find.text('AI 定制'), findsOneWidget);

    // Switch default rhythm preference
    await tester.tap(find.text('高效打卡'));
    await tester.pumpAndSettle();
    expect(find.textContaining('偏爱「高效打卡」'), findsOneWidget);

    // Scroll down past bottom tab bar and open AI quota breakdown sheet
    await tester.drag(find.byType(ListView), const Offset(0, -320));
    await tester.pumpAndSettle();
    await tester.tap(find.text('每日 AI 免费额度'));
    await tester.pumpAndSettle();
    expect(find.text('AI 行程生成'), findsOneWidget);
    expect(find.text('我知道了'), findsOneWidget);
    await tester.tap(find.text('我知道了'));
    await tester.pumpAndSettle();

    // Scroll further to delete account button and open destructive confirmation sheet
    await tester.drag(find.byType(ListView), const Offset(0, -600));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView), const Offset(0, -400));
    await tester.pumpAndSettle();
    await tester.tap(find.text('注销账号并清除数据'));
    await tester.pumpAndSettle();
    expect(find.text('确认注销'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('00 SplashScreen renders brand bird choreography and skip action without overflow',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(412, 915));
    await tester.pumpWidget(
      _wrapWithApp(
        const SplashScreen(disableAutoNavigate: true),
        textScale: 1.2,
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('晴途 QingTu'), findsOneWidget);
    expect(find.text('说一句话，自由出发'), findsOneWidget);
    expect(find.text('跳过'), findsOneWidget);
    expect(find.byType(CustomPaint), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('01 LoginScreen validates phone, sends SMS countdown, and opens consent sheet',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(412, 915));
    final mockAuthRepo = _MockAuthRepository();
    when(() => mockAuthRepo.requestSmsCode('13800136620')).thenAnswer((_) async {});
    when(() => mockRepo.listTrips()).thenAnswer((_) async => const []);

    await tester.pumpWidget(
      _wrapWithApp(
        const LoginScreen(),
        overrides: [
          tokenStorageProvider.overrideWithValue(mockStorage),
          tripRepositoryProvider.overrideWithValue(mockRepo),
          authRepositoryProvider.overrideWithValue(mockAuthRepo),
        ],
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('欢迎来到晴途'), findsOneWidget);
    expect(find.text('先逛逛'), findsOneWidget);
    expect(find.text('微信一键登录'), findsOneWidget);
    expect(find.text('Apple 登录'), findsOneWidget);

    // Tapping WeChat quick login shows gentle "not yet open" notice
    await tester.tap(find.text('微信一键登录'));
    await tester.pumpAndSettle();
    expect(find.text('暂未开放，请先使用手机号登录'), findsOneWidget);

    // Enter valid phone and request SMS code -> enters 60s countdown
    await tester.enterText(find.byType(TextField).first, '13800136620');
    await tester.pump();
    await tester.tap(find.text('获取验证码'));
    await tester.pumpAndSettle();
    expect(find.textContaining('s 后重发'), findsOneWidget);

    // Enter 6-digit code and tap login without ticking agreement -> opens consent intercept sheet
    await tester.enterText(find.byType(TextField).last, '123456');
    await tester.pump();
    await tester.tap(find.text('登录 / 注册'));
    await tester.pumpAndSettle();
    expect(find.text('同意协议并继续登录'), findsOneWidget);
    expect(find.text('同意并继续'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('09 ProfileScreen renders guest banner and login CTA when in guest session',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(412, 915));
    final mockAuthRepo = _MockAuthRepository();
    when(() => mockRepo.listTrips()).thenAnswer((_) async => const []);
    when(mockAuthRepo.loginAsGuest).thenAnswer(
      (_) async => const AuthSession.guest(userId: 'g-1'),
    );

    final container = ProviderContainer(
      overrides: [
        tokenStorageProvider.overrideWithValue(mockStorage),
        tripRepositoryProvider.overrideWithValue(mockRepo),
        authRepositoryProvider.overrideWithValue(mockAuthRepo),
      ],
    );
    addTearDown(container.dispose);
    await container.read(authControllerProvider.notifier).loginAsGuest();

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: buildQtLightTheme(),
          home: const ProfileScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('晴途游客'), findsOneWidget);
    expect(find.text('去登录 →'), findsOneWidget);
    expect(find.text('游客模式 · 去登录'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
