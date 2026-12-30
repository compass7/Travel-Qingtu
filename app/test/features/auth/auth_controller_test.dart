import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qingtu_app/core/network/dio_client.dart';
import 'package:qingtu_app/core/storage/token_storage.dart';
import 'package:qingtu_app/features/auth/domain/auth_models.dart';
import 'package:qingtu_app/features/auth/domain/auth_repository.dart';
import 'package:qingtu_app/features/auth/presentation/providers/auth_providers.dart';
import 'package:qingtu_app/features/profile/domain/profile_models.dart';
import 'package:qingtu_app/features/profile/presentation/providers/profile_providers.dart';

class _MockAuthRepository extends Mock implements AuthRepository {}

class _MockTokenStorage extends Mock implements TokenStorage {}

void main() {
  late _MockAuthRepository mockAuthRepo;
  late _MockTokenStorage mockStorage;

  setUp(() {
    mockAuthRepo = _MockAuthRepository();
    mockStorage = _MockTokenStorage();
    when(() => mockStorage.saveProfilePrefsJson(any())).thenAnswer((_) async {});
  });

  group('Auth domain helpers', () {
    test('validates mainland China phones and masks middle 4 digits', () {
      expect(isValidChinaPhone('13800136620'), isTrue);
      expect(isValidChinaPhone('12800136620'), isFalse);
      expect(isValidChinaPhone('1380013'), isFalse);
      expect(maskPhoneNumber('13800136620'), '138****6620');
    });
  });

  group('AuthController', () {
    test('loginAsGuest transitions session to guest status', () async {
      when(() => mockAuthRepo.loginAsGuest()).thenAnswer(
        (_) async => const AuthSession.guest(userId: 'u-guest'),
      );

      final container = ProviderContainer(
        overrides: [authRepositoryProvider.overrideWithValue(mockAuthRepo)],
      );
      addTearDown(container.dispose);

      final session = await container.read(authControllerProvider.notifier).loginAsGuest();
      expect(session.isGuest, isTrue);
      expect(container.read(authControllerProvider).status, AuthStatus.guest);
    });

    test('loginWithPhone updates session with masked account', () async {
      when(
        () => mockAuthRepo.loginWithPhone(phone: '13800136620', code: '123456'),
      ).thenAnswer(
        (_) async => const AuthSession(
          userId: 'u-1',
          nickname: '林风',
        ),
      );

      final container = ProviderContainer(
        overrides: [authRepositoryProvider.overrideWithValue(mockAuthRepo)],
      );
      addTearDown(container.dispose);

      final session = await container
          .read(authControllerProvider.notifier)
          .loginWithPhone(phone: '13800136620', code: '123456');

      expect(session.isAuthenticated, isTrue);
      expect(session.maskedAccount, '138****6620');
      expect(session.nickname, '林风');
    });

    test('deleteAccount invokes repository and clears session to unauthenticated', () async {
      when(() => mockAuthRepo.deleteAccount()).thenAnswer((_) async {});

      final container = ProviderContainer(
        overrides: [authRepositoryProvider.overrideWithValue(mockAuthRepo)],
      );
      addTearDown(container.dispose);

      await container.read(authControllerProvider.notifier).deleteAccount();
      verify(() => mockAuthRepo.deleteAccount()).called(1);
      expect(container.read(authControllerProvider).hasSession, isFalse);
    });
  });

  group('ProfilePrefs persistence & inspirations', () {
    test('serializes and restores UserTravelPrefs including custom habits and removals', () {
      const prefs = UserTravelPrefs(
        defaultRhythm: '张弛有度',
        defaultHabits: ['不早起（10点后出发）', '不吃辣'],
        customHabits: ['不吃辣'],
        homeCity: '杭州',
        budgetTier: '精致轻奢',
        removedInspirationIds: ['fav-dali'],
      );
      final restored = UserTravelPrefs.fromJsonString(prefs.toJsonString());
      expect(restored.defaultRhythm, '张弛有度');
      expect(restored.homeCity, '杭州');
      expect(restored.budgetTier, '精致轻奢');
      expect(restored.customHabits, ['不吃辣']);
      expect(restored.visibleInspirations.length, 1);
      expect(restored.visibleInspirations.first.id, 'fav-okinawa');
    });

    test('ProfilePrefs mutators update state and trigger storage persistence', () async {
      final container = ProviderContainer(
        overrides: [tokenStorageProvider.overrideWithValue(mockStorage)],
      );
      addTearDown(container.dispose);

      final notifier = container.read(profilePrefsProvider.notifier)
        ..addCustomHabit('带宠物同行')
        ..setHomeCity('成都')
        ..setBudgetTier('精致轻奢')
        ..removeInspiration('fav-okinawa');

      final state = container.read(profilePrefsProvider);
      expect(state.customHabits, contains('带宠物同行'));
      expect(state.defaultHabits, contains('带宠物同行'));
      expect(state.homeCity, '成都');
      expect(state.budgetTier, '精致轻奢');
      expect(state.visibleInspirations.length, 1);

      notifier.restoreAllInspirations();
      expect(container.read(profilePrefsProvider).visibleInspirations.length, 2);
    });
  });
}
