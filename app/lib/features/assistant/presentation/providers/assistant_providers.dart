import 'package:qingtu_app/core/network/dio_client.dart';
import 'package:qingtu_app/features/assistant/data/assistant_repository_impl.dart';
import 'package:qingtu_app/features/assistant/domain/assistant_repository.dart';
import 'package:qingtu_app/features/assistant/domain/intent_models.dart';
import 'package:qingtu_app/features/profile/presentation/providers/profile_providers.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'assistant_providers.g.dart';

@riverpod
AssistantRepository assistantRepository(Ref ref) {
  return AssistantRepositoryImpl(ref.watch(dioProvider));
}

/// Shared draft intent state across 01 Welcome, 03 Chat, 04 Voice, and 05 Confirm screens.
@Riverpod(keepAlive: true)
class DraftIntent extends _$DraftIntent {
  @override
  TravelIntent build() {
    final prefs = ref.read(profilePrefsProvider);
    return TravelIntent(
      rhythm: prefs.defaultRhythm,
      constraints: prefs.defaultHabits,
    );
  }

  void applyIntent(TravelIntent next) {
    final prefs = ref.read(profilePrefsProvider);
    state = next.copyWith(
      rhythm: next.rhythm ?? prefs.defaultRhythm,
      constraints: next.constraints.isEmpty ? prefs.defaultHabits : next.constraints,
    );
  }

  void seedRawInput({required String rawInput, required String inputSource}) {
    state = state.copyWith(rawInput: rawInput, inputSource: inputSource);
  }

  void reset() {
    final prefs = ref.read(profilePrefsProvider);
    state = TravelIntent(
      rhythm: prefs.defaultRhythm,
      constraints: prefs.defaultHabits,
    );
  }
}

/// Multi-turn chat state controller for Screen 03 (/assistant/chat).
@riverpod
class ChatController extends _$ChatController {
  @override
  AsyncValue<List<ChatTurn>> build() {
    return const AsyncData([
      ChatTurn(
        role: 'assistant',
        content: '你好，我是晴途 AI。直接告诉我你想去哪、玩几天、预算多少、喜欢什么节奏，我来为你整理专属行程。',
      ),
    ]);
  }

  Future<void> sendMessage(String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;

    final current = state.value ?? const <ChatTurn>[];
    final updated = [...current, ChatTurn(role: 'user', content: trimmed)];
    state = AsyncData(updated);

    final storage = ref.read(tokenStorageProvider);
    await ensureAuthenticated(storage);

    try {
      final result = await ref.read(assistantRepositoryProvider).parseIntent(
            messages: updated,
            inputSource: 'text',
          );
      if (!ref.mounted) return;
      ref.read(draftIntentProvider.notifier).applyIntent(result.intent);
      final reply = result.followUp ?? '收到！我已经为你整理好核心需求，点击下方卡片核对偏好并生成行程。';
      state = AsyncData([
        ...updated,
        ChatTurn(role: 'assistant', content: reply, parsedIntent: result.intent),
      ]);
    } on Object catch (err, st) {
      if (!ref.mounted) return;
      state = AsyncError(err, st);
    }
  }
}
