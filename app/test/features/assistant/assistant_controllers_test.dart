import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qingtu_app/core/network/app_error.dart';
import 'package:qingtu_app/core/network/dio_client.dart';
import 'package:qingtu_app/core/storage/token_storage.dart';
import 'package:qingtu_app/features/assistant/domain/assistant_repository.dart';
import 'package:qingtu_app/features/assistant/domain/intent_models.dart';
import 'package:qingtu_app/features/assistant/presentation/providers/assistant_providers.dart';

class _MockAssistantRepository extends Mock implements AssistantRepository {}

class _MockTokenStorage extends Mock implements TokenStorage {}

void main() {
  late _MockAssistantRepository mockRepo;
  late _MockTokenStorage mockStorage;

  setUp(() {
    mockRepo = _MockAssistantRepository();
    mockStorage = _MockTokenStorage();
    when(() => mockStorage.readAccessToken()).thenAnswer((_) async => 'valid-jwt');
  });

  group('DraftIntent (keepAlive)', () {
    test('retains seeded rawInput across navigation without active listeners', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      container.read(draftIntentProvider.notifier).seedRawInput(
            rawInput: '一个人去大理慢游 3 天，预算 3500',
            inputSource: 'text',
          );

      // Pump microtasks to ensure provider was NOT auto-disposed
      await Future<void>.delayed(Duration.zero);

      final draft = container.read(draftIntentProvider);
      expect(draft.rawInput, '一个人去大理慢游 3 天，预算 3500');
      expect(draft.inputSource, 'text');
    });
  });

  group('ChatController', () {
    test('appends user + assistant turn and hydrates draftIntentProvider', () async {
      const parsed = TravelIntent(
        destination: '云南 · 大理',
        daysCount: 3,
        budget: 3500,
        companions: '独自出行',
        rhythm: '松弛慢游',
      );
      when(
        () => mockRepo.parseIntent(
          messages: any(named: 'messages'),
          inputSource: 'text',
        ),
      ).thenAnswer(
        (_) async => const IntentParseResult(
          intent: parsed,
          missing: ['start_date'],
          followUp: '打算什么时候出发呢？',
        ),
      );

      final container = ProviderContainer(
        overrides: [
          tokenStorageProvider.overrideWithValue(mockStorage),
          assistantRepositoryProvider.overrideWithValue(mockRepo),
        ],
      );
      addTearDown(container.dispose);

      await container.read(chatControllerProvider.notifier).sendMessage('想去大理玩3天');

      final turns = container.read(chatControllerProvider).value!;
      expect(turns.length, 3);
      expect(turns[1].role, 'user');
      expect(turns[2].role, 'assistant');
      expect(turns[2].parsedIntent?.destination, '云南 · 大理');
      expect(container.read(draftIntentProvider).destination, '云南 · 大理');
      expect(container.read(draftIntentProvider).budget, 3500);
    });

    test('transitions to AsyncError when parseIntent throws AppError', () async {
      when(
        () => mockRepo.parseIntent(
          messages: any(named: 'messages'),
          inputSource: 'text',
        ),
      ).thenThrow(
        const AppError(
          code: AppErrorCode.quotaExceeded,
          message: '今日额度已用完',
          statusCode: 429,
        ),
      );

      final container = ProviderContainer(
        overrides: [
          tokenStorageProvider.overrideWithValue(mockStorage),
          assistantRepositoryProvider.overrideWithValue(mockRepo),
        ],
      );
      addTearDown(container.dispose);

      await container.read(chatControllerProvider.notifier).sendMessage('想去大理玩3天');

      final state = container.read(chatControllerProvider);
      expect(state.hasError, isTrue);
      expect(state.error, isA<AppError>());
    });
  });
}
