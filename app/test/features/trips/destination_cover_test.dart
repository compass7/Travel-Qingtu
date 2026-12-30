import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qingtu_app/core/network/dio_client.dart';
import 'package:qingtu_app/core/theme/qt_theme.dart';
import 'package:qingtu_app/core/widgets/qt_destination_cover.dart';
import 'package:qingtu_app/core/widgets/qt_scenic_art.dart';
import 'package:qingtu_app/features/assistant/domain/assistant_repository.dart';
import 'package:qingtu_app/features/assistant/domain/intent_models.dart';
import 'package:qingtu_app/features/assistant/presentation/providers/assistant_providers.dart';
import 'package:qingtu_app/features/assistant/presentation/screens/confirm_screen.dart';

class _MockAssistantRepository extends Mock implements AssistantRepository {}

void main() {
  group('resolveQtMediaUrl', () {
    test('returns null for null or blank inputs', () {
      expect(resolveQtMediaUrl(null), isNull);
      expect(resolveQtMediaUrl(''), isNull);
      expect(resolveQtMediaUrl('   '), isNull);
    });

    test('resolves relative API paths against kApiBaseUrl', () {
      expect(
        resolveQtMediaUrl('/v1/media/covers/curated_okinawa_hero.webp'),
        '$kApiBaseUrl/v1/media/covers/curated_okinawa_hero.webp',
      );
      expect(
        resolveQtMediaUrl('v1/media/covers/curated_dali_thumb.webp'),
        '$kApiBaseUrl/v1/media/covers/curated_dali_thumb.webp',
      );
    });

    test('preserves absolute http/https URLs unchanged', () {
      const url = 'https://cdn.example.com/covers/kyoto_hero.webp';
      expect(resolveQtMediaUrl(url), url);
    });
  });

  group('QtDestinationCover', () {
    testWidgets('hero and thumb fall back cleanly to QtScenicArt when imageUrl is null',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: buildQtLightTheme(),
          home: const Scaffold(
            body: Column(
              children: [
                SizedBox(
                  width: 340,
                  height: 122,
                  child: QtDestinationCover.hero(destination: '日本 · 冲绳'),
                ),
                SizedBox(
                  width: 54,
                  height: 54,
                  child: QtDestinationCover.thumb(destination: '云南 · 大理'),
                ),
              ],
            ),
          ),
        ),
      );

      expect(find.byType(QtScenicArt), findsNWidgets(2));
      expect(find.byType(Image), findsNothing);
    });
  });

  group('ConfirmScreen destination cover preview', () {
    testWidgets('fetches landmark preview on mount and updates on quick chip tap', (tester) async {
      await tester.binding.setSurfaceSize(const Size(412, 915));
      final mockRepo = _MockAssistantRepository();

      when(() => mockRepo.fetchDestinationCover('云南 · 大理')).thenAnswer(
        (_) async => const DestinationCoverPreview(
          landmarkName: '洱海生态廊道',
          source: 'curated',
        ),
      );
      when(() => mockRepo.fetchDestinationCover('日本 · 冲绳')).thenAnswer(
        (_) async => const DestinationCoverPreview(
          landmarkName: '古宇利大桥与翡翠海滩',
          source: 'curated',
        ),
      );

      final container = ProviderContainer(
        overrides: [
          assistantRepositoryProvider.overrideWithValue(mockRepo),
        ],
      );
      addTearDown(container.dispose);
      container.read(draftIntentProvider.notifier).applyIntent(
            const TravelIntent(
              destination: '云南 · 大理',
              daysCount: 4,
              budget: 6000,
              companions: '情侣双人',
              rhythm: '松弛慢游',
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

      expect(find.text('代表地标 · 洱海生态廊道'), findsOneWidget);
      verify(() => mockRepo.fetchDestinationCover('云南 · 大理')).called(1);

      await tester.tap(find.text('冲绳'));
      await tester.pumpAndSettle();

      expect(find.text('代表地标 · 古宇利大桥与翡翠海滩'), findsOneWidget);
      verify(() => mockRepo.fetchDestinationCover('日本 · 冲绳')).called(1);
      expect(tester.takeException(), isNull);
    });
  });
}
