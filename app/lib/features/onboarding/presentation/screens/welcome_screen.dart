import 'dart:async';

import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qingtu_app/core/network/dio_client.dart';
import 'package:qingtu_app/core/theme/qt_colors.dart';
import 'package:qingtu_app/core/widgets/qt_common_widgets.dart';
import 'package:qingtu_app/core/widgets/qt_icons.dart';
import 'package:qingtu_app/core/widgets/qt_scenic_art.dart';
import 'package:qingtu_app/features/assistant/presentation/providers/assistant_providers.dart';

/// Page 01: Welcome & AI Quick-Start Screen (/welcome) — 1:1 aligned with prototype.
class WelcomeScreen extends ConsumerWidget {
  const WelcomeScreen({super.key});

  static const _quickPrompts = <(String, String)>[
    (
      '“下个月去冲绳 4 天，预算 8000，不想早起”',
      '下个月想和对象去冲绳玩 4 天，预算 8000，不想早起想看海喝咖啡',
    ),
    (
      '“和朋友去阿勒泰 5 天，看禾木晨雾和雪山”',
      '想和朋友去阿勒泰玩 5 天，预算 9000，想看禾木晨雾和喀纳斯蓝水',
    ),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(gradient: QtColors.welcomeBgGradient),
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(22, 10, 22, 24),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: (constraints.maxHeight - 34).clamp(0.0, double.infinity),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Top row: brand pill + My Trips pill
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Container(
                                padding: const EdgeInsets.fromLTRB(7, 5, 12, 5),
                                decoration: BoxDecoration(
                                  color: const Color(0xE0FFFFFF),
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(color: const Color(0x2938A3F1)),
                                ),
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    QtBirdAvatar(size: 24),
                                    SizedBox(width: 7),
                                    Text(
                                      '晴途 · 自由飞翔',
                                      style: TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w700,
                                        color: QtColors.blue700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              QtNavTextButton(
                                label: '我的行程',
                                onTap: () async {
                                  await ref.read(tokenStorageProvider).markOnboardingSeen();
                                  if (context.mounted) context.go('/');
                                },
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          // Hero Scenic Art Box (218px) with soaring bird + 2 floating glass chips
                          Container(
                            height: 218,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(26),
                              border: Border.all(color: const Color(0x2938A3F1)),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0x3D1F87D8),
                                  blurRadius: 36,
                                  spreadRadius: -18,
                                  offset: Offset(0, 18),
                                ),
                              ],
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(25),
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  const QtScenicArt(assetKey: 'welcome'),
                                  // Free soaring white bird mascot with soft sunlit sky halo (completely untethered)
                                  Center(
                                    child: Padding(
                                      padding: const EdgeInsets.only(bottom: 12, left: 6),
                                      child: Stack(
                                        alignment: Alignment.center,
                                        children: [
                                          Container(
                                            width: 112,
                                            height: 112,
                                            decoration: const BoxDecoration(
                                              shape: BoxShape.circle,
                                              gradient: RadialGradient(
                                                colors: [
                                                  Color(0x52FFFFFF),
                                                  Color(0x1438A3F1),
                                                  Color(0x00FFFFFF),
                                                ],
                                              ),
                                            ),
                                          ),
                                          const QtSvgIcon(
                                            QtIcon.birdPlane,
                                            size: 108,
                                            color: Colors.white,
                                          ),
                                        ],
                                      )
                                          .animate(onPlay: (c) => c.repeat(reverse: true))
                                          .moveY(
                                            begin: 2,
                                            end: -8,
                                            duration: 2400.ms,
                                            curve: Curves.easeInOut,
                                          )
                                          .moveX(
                                            begin: -3,
                                            end: 4,
                                            duration: 2400.ms,
                                            curve: Curves.easeInOut,
                                          )
                                          .rotate(
                                            begin: 0.01,
                                            end: -0.025,
                                            duration: 2400.ms,
                                            curve: Curves.easeInOut,
                                          ),
                                    ),
                                  ),
                                  // Top-left floating chip
                                  const Positioned(
                                    top: 14,
                                    left: 14,
                                    child: _FloatingWelcomeChip(
                                      icon: QtIcon.mic,
                                      label: '“去冲绳看海 4 天，说走就走”',
                                    ),
                                  ),
                                  // Bottom-right floating chip
                                  const Positioned(
                                    bottom: 14,
                                    right: 14,
                                    child: _FloatingWelcomeChip(
                                      icon: QtIcon.birdSm,
                                      label: '晴羽 AI 已备好自由路线',
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Headline with Glacier-Blue highlighted "AI" (aligned at bottom block like prototype)
                          const Text.rich(
                            TextSpan(
                              style: TextStyle(
                                fontSize: 27.5,
                                fontWeight: FontWeight.w800,
                                height: 1.24,
                                letterSpacing: -0.6,
                                color: QtColors.ink,
                              ),
                              children: [
                                TextSpan(text: '说一句话，'),
                                TextSpan(
                                  text: 'AI',
                                  style: TextStyle(color: QtColors.blue600),
                                ),
                                TextSpan(text: ' 为你\n定制专属旅行计划'),
                              ],
                            ),
                          ),
                          const SizedBox(height: 10),
                          const Text(
                            '支持语音直说或文字对话，自动梳理每日景点、餐饮与交通衔接，告别繁琐做攻略。',
                            style: TextStyle(
                              fontSize: 14,
                              height: 1.55,
                              color: QtColors.inkSub,
                            ),
                          ),
                          const SizedBox(height: 16),
                          // 2 quick prompt rows
                          for (final (display, fullPrompt) in _quickPrompts) ...[
                            Semantics(
                              button: true,
                              label: '快捷体验 $display',
                              child: Material(
                                color: QtColors.blue50,
                                borderRadius: BorderRadius.circular(14),
                                child: InkWell(
                                  onTap: () async {
                                    await ref.read(tokenStorageProvider).markOnboardingSeen();
                                    ref.read(draftIntentProvider.notifier).seedRawInput(
                                          rawInput: fullPrompt,
                                          inputSource: 'text',
                                        );
                                    if (context.mounted) {
                                      unawaited(context.push('/assistant/chat'));
                                    }
                                  },
                                  borderRadius: BorderRadius.circular(14),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 13,
                                      vertical: 11,
                                    ),
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(color: QtColors.blue100),
                                    ),
                                    child: Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            display,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: 13.5,
                                              color: QtColors.ink,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        const QtSvgIcon(
                                          QtIcon.arrowRight,
                                          size: 16,
                                          color: QtColors.blue500,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                          ],
                          const SizedBox(height: 10),
                          // Side-by-side dual pill CTAs
                          Row(
                            children: [
                              Expanded(
                                child: QtPrimaryCta(
                                  icon: QtIcon.mic,
                                  label: '语音定制',
                                  height: 50,
                                  fontSize: 15,
                                  onPressed: () async {
                                    await ref.read(tokenStorageProvider).markOnboardingSeen();
                                    if (context.mounted) {
                                      unawaited(context.push('/assistant/voice'));
                                    }
                                  },
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: QtSecondaryCta(
                                  icon: QtIcon.keyboard,
                                  label: '文字对话',
                                  height: 50,
                                  fontSize: 15,
                                  onPressed: () async {
                                    await ref.read(tokenStorageProvider).markOnboardingSeen();
                                    if (context.mounted) {
                                      unawaited(context.push('/assistant/chat'));
                                    }
                                  },
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _FloatingWelcomeChip extends StatelessWidget {
  const _FloatingWelcomeChip({
    required this.icon,
    required this.label,
  });

  final QtIcon icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
      decoration: BoxDecoration(
        color: const Color(0xEBFFFFFF),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0x2938A3F1)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1A152C42),
            blurRadius: 18,
            spreadRadius: -6,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          QtSvgIcon(icon, size: 16, color: QtColors.blue500),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: QtColors.ink,
            ),
          ),
        ],
      ),
    );
  }
}
