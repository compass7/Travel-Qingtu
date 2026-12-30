import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qingtu_app/core/theme/qt_colors.dart';
import 'package:qingtu_app/core/widgets/qt_bottom_tab_bar.dart';
import 'package:qingtu_app/core/widgets/qt_common_widgets.dart';
import 'package:qingtu_app/core/widgets/qt_destination_cover.dart';
import 'package:qingtu_app/core/widgets/qt_icons.dart';
import 'package:qingtu_app/features/assistant/presentation/providers/assistant_providers.dart';
import 'package:qingtu_app/features/trips/domain/trip_models.dart';
import 'package:qingtu_app/features/trips/presentation/providers/trip_providers.dart';

/// Page 02: Home — My Trips Screen (/) — 1:1 aligned with prototype.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tripsState = ref.watch(tripListProvider);
    final tripCount = tripsState.value?.length ?? 0;

    return Scaffold(
      body: Stack(
        children: [
          Column(
            children: [
              // Custom Home Header (eyebrow + large 25px title + count pill)
              SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 10, 20, 12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              QtSvgIcon(QtIcon.birdSm, size: 17, color: QtColors.blue500),
                              SizedBox(width: 5),
                              Text(
                                '晴途 · 说走就走',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: QtColors.blue600,
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: 3),
                          Text(
                            '我的行程',
                            style: TextStyle(
                              fontSize: 27,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.6,
                              height: 1.15,
                              color: QtColors.ink,
                            ),
                          ),
                        ],
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: QtColors.blue100,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          '$tripCount 份计划',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: QtColors.blue700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: switch (tripsState) {
                  AsyncLoading() => const Center(child: CircularProgressIndicator()),
                  AsyncError(:final error) => Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text('$error', textAlign: TextAlign.center),
                            const SizedBox(height: 14),
                            SizedBox(
                              width: 160,
                              child: QtPrimaryCta(
                                label: '重试加载',
                                height: 42,
                                fontSize: 13.5,
                                onPressed: () => ref.read(tripListProvider.notifier).refresh(),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  AsyncData(:final value) when value.isEmpty => _EmptyTripsState(
                      onStartVoice: () => unawaited(context.push('/assistant/voice')),
                      onStartChat: () => unawaited(context.push('/assistant/chat')),
                      onOpenWelcome: () => context.go('/welcome'),
                    ),
                  AsyncData(:final value) => RefreshIndicator(
                      onRefresh: () => ref.read(tripListProvider.notifier).refresh(),
                      child: ListView(
                        padding: const EdgeInsets.fromLTRB(20, 4, 20, 114),
                        children: [
                          // Section: Recent custom trip + Inspiration screen shortcut
                          Padding(
                            padding: const EdgeInsets.fromLTRB(2, 2, 2, 10),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text(
                                  '最近定制',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                    color: QtColors.inkSub,
                                  ),
                                ),
                                QtNavTextButton(
                                  label: '灵感首屏',
                                  fontSize: 11,
                                  onTap: () => context.go('/welcome'),
                                ),
                              ],
                            ),
                          ),
                          _HeroTripCard(
                            trip: value.first,
                            onTap: () => unawaited(context.push('/trips/${value.first.id}')),
                          ),
                          if (value.length > 1) ...[
                            const SizedBox(height: 18),
                            const Padding(
                              padding: EdgeInsets.fromLTRB(2, 0, 2, 10),
                              child: Text(
                                '已保存计划',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: QtColors.inkSub,
                                ),
                              ),
                            ),
                            for (final trip in value.skip(1)) ...[
                              _CompactTripCard(
                                trip: trip,
                                onTap: () => unawaited(context.push('/trips/${trip.id}')),
                                onDelete: () => _handleDelete(context, ref, trip),
                              ),
                              const SizedBox(height: 10),
                            ],
                          ],
                        ],
                      ),
                    ),
                },
              ),
            ],
          ),
          // Lightweight 3-Tab bottom navigation bar (行程 / AI 定制悬浮球 / 我的)
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: QtBottomTabBar(
              activeTab: QtMainTab.home,
              onTripsTap: () {},
              onAiOrbTap: () => unawaited(
                showQtAiLauncherSheet(
                  context: context,
                  onVoiceTap: () => unawaited(context.push('/assistant/voice')),
                  onChatTap: () => unawaited(context.push('/assistant/chat')),
                  onQuickPromptTap: (prompt) {
                    ref.read(draftIntentProvider.notifier).seedRawInput(
                          rawInput: prompt,
                          inputSource: 'text',
                        );
                    unawaited(context.push('/assistant/chat'));
                  },
                  onWelcomeTap: () => context.go('/welcome'),
                ),
              ),
              onProfileTap: () => context.go('/profile'),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _handleDelete(
    BuildContext context,
    WidgetRef ref,
    TripSummaryModel trip,
  ) async {
    await ref.read(tripListProvider.notifier).deleteTrip(trip.id);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 3),
          content: Text('已删除「${trip.destination}」'),
          action: SnackBarAction(
            label: '撤销',
            onPressed: () => ref.read(tripListProvider.notifier).restoreTrip(trip.id),
          ),
        ),
      );
  }
}

class _HeroTripCard extends StatelessWidget {
  const _HeroTripCard({
    required this.trip,
    required this.onTap,
  });

  final TripSummaryModel trip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '打开最近定制行程 ${trip.destination}',
      child: Container(
        decoration: BoxDecoration(
          color: QtColors.surface,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: const Color(0x2938A3F1)),
          boxShadow: QtColors.cardShadow,
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 122px Dual-Size Landmark Cover (~3:1) with top scrim & frosted glass pills
              SizedBox(
                height: 122,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    QtDestinationCover.hero(
                      destination: trip.destination,
                      imageUrl: trip.coverImageUrl,
                    ),
                    Positioned(
                      top: 11,
                      left: 13,
                      right: 13,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          QtGlassPill(
                            icon: QtIcon.calendar,
                            label: formatDateRange(trip.startDate, trip.daysCount),
                          ),
                          QtGlassPill(
                            label:
                                '${trip.inputSource == 'voice' ? '语音定制' : '文字定制'} · ${trip.daysCount}天',
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            trip.destination,
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.3,
                              color: QtColors.ink,
                            ),
                          ),
                        ),
                        Container(
                          width: 30,
                          height: 30,
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            color: QtColors.blue50,
                          ),
                          alignment: Alignment.center,
                          child: const QtSvgIcon(
                            QtIcon.arrowRight,
                            size: 16,
                            color: QtColors.blue600,
                          ),
                        ),
                      ],
                    ),
                    if (trip.tagline != null && trip.tagline!.isNotEmpty) ...[
                      const SizedBox(height: 5),
                      Text(
                        trip.tagline!,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13.5,
                          height: 1.45,
                          color: QtColors.inkSub,
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        QtMetaPill(
                          icon: QtIcon.users,
                          label: trip.companions,
                          accent: true,
                        ),
                        QtMetaPill(label: '预算 ¥${formatYen(trip.budget)}'),
                        QtMetaPill(label: trip.rhythm),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CompactTripCard extends StatelessWidget {
  const _CompactTripCard({
    required this.trip,
    required this.onTap,
    required this.onDelete,
  });

  final TripSummaryModel trip;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return QtCard(
      onTap: onTap,
      padding: const EdgeInsets.fromLTRB(12, 12, 8, 12),
      semanticLabel: '打开行程 ${trip.destination} ${trip.daysCount} 天',
      child: Row(
        children: [
          Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0x2438A3F1)),
            ),
            clipBehavior: Clip.antiAlias,
            child: QtDestinationCover.thumb(
              destination: trip.destination,
              imageUrl: trip.thumbImageUrl ?? trip.coverImageUrl,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        trip.destination,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: QtColors.ink,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: QtColors.blue50,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        '${trip.daysCount}天',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: QtColors.blue600,
                        ),
                      ),
                    ),
                  ],
                ),
                if (trip.tagline != null && trip.tagline!.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                    trip.tagline!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12, color: QtColors.inkSub),
                  ),
                ],
                const SizedBox(height: 5),
                Text(
                  '${formatDateRange(trip.startDate, trip.daysCount)} · ¥${formatYen(trip.budget)}',
                  style: const TextStyle(fontSize: 11, color: QtColors.inkTertiary),
                ),
              ],
            ),
          ),
          Semantics(
            button: true,
            label: '删除行程',
            child: IconButton(
              onPressed: onDelete,
              icon: const QtSvgIcon(QtIcon.trash, size: 15, color: QtColors.inkTertiary),
              constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyTripsState extends StatelessWidget {
  const _EmptyTripsState({
    required this.onStartVoice,
    required this.onStartChat,
    required this.onOpenWelcome,
  });

  final VoidCallback onStartVoice;
  final VoidCallback onStartChat;
  final VoidCallback onOpenWelcome;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(32, 16, 32, 120),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const QtBirdLogo(size: 72),
            const SizedBox(height: 16),
            const Text(
              '还没有定制过行程',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: QtColors.ink,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              '用语音或文字说出想法，AI 30 秒\n为你规划第一份顺路旅行计划',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, height: 1.55, color: QtColors.inkSub),
            ),
            const SizedBox(height: 22),
            SizedBox(
              width: 220,
              child: QtPrimaryCta(
                icon: QtIcon.mic,
                label: '语音定制第一份行程',
                height: 46,
                fontSize: 14,
                onPressed: onStartVoice,
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: 220,
              child: QtSecondaryCta(
                icon: QtIcon.keyboard,
                label: '文字对话定制',
                height: 44,
                fontSize: 13.5,
                onPressed: onStartChat,
              ),
            ),
            const SizedBox(height: 10),
            QtNavTextButton(label: '回到灵感首屏', onTap: onOpenWelcome),
          ],
        ),
      ),
    );
  }
}
