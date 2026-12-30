import 'dart:ui';

import 'package:material_ui/material_ui.dart';
import 'package:qingtu_app/core/theme/qt_colors.dart';
import 'package:qingtu_app/core/widgets/qt_common_widgets.dart';
import 'package:qingtu_app/core/widgets/qt_icons.dart';

/// Top-level primary tabs sharing the lightweight 3-Tab bottom navigation bar.
enum QtMainTab { home, profile }

/// Lightweight 3-Tab glacier-blue bottom navigation bar (行程 / AI 定制悬浮球 / 我的).
/// Pure core design-system component (zero feature imports).
class QtBottomTabBar extends StatelessWidget {
  const QtBottomTabBar({
    required this.activeTab,
    required this.onTripsTap,
    required this.onAiOrbTap,
    required this.onProfileTap,
    super.key,
  });

  final QtMainTab activeTab;
  final VoidCallback onTripsTap;
  final VoidCallback onAiOrbTap;
  final VoidCallback onProfileTap;

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.bottomCenter,
      children: [
        ClipRect(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
            child: Container(
              height: 70 + bottomInset,
              padding: EdgeInsets.fromLTRB(18, 6, 18, bottomInset + 6),
              decoration: const BoxDecoration(
                color: Color(0xF0FFFFFF),
                border: Border(top: BorderSide(color: Color(0x2438A3F1))),
                boxShadow: [
                  BoxShadow(
                    color: Color(0x291F87D8),
                    blurRadius: 28,
                    spreadRadius: -14,
                    offset: Offset(0, -10),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Expanded(
                    child: _TabNavItem(
                      icon: QtIcon.compass,
                      label: '行程',
                      active: activeTab == QtMainTab.home,
                      onTap: onTripsTap,
                    ),
                  ),
                  // Reserve space for elevated center AI orb + label
                  const SizedBox(
                    width: 84,
                    child: Align(
                      alignment: Alignment.bottomCenter,
                      child: Padding(
                        padding: EdgeInsets.only(bottom: 4),
                        child: Text(
                          'AI 定制',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: QtColors.blue600,
                            height: 1.1,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: _TabNavItem(
                      icon: QtIcon.user,
                      label: '我的',
                      active: activeTab == QtMainTab.profile,
                      onTap: onProfileTap,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),

        // Elevated glacier-blue AI floating orb protruding above the bar
        Positioned(
          bottom: 24 + bottomInset,
          child: Semantics(
            button: true,
            label: 'AI 定制行程',
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: QtColors.orbGradient,
                border: Border.all(color: Colors.white, width: 4),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x9E38A3F1),
                    blurRadius: 24,
                    spreadRadius: -8,
                    offset: Offset(0, 12),
                  ),
                ],
              ),
              child: Material(
                color: Colors.transparent,
                shape: const CircleBorder(),
                child: InkWell(
                  onTap: onAiOrbTap,
                  customBorder: const CircleBorder(),
                  child: const SizedBox(
                    width: 56,
                    height: 56,
                    child: Center(
                      child: QtSvgIcon(QtIcon.sparkle, size: 23, color: Colors.white),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _TabNavItem extends StatelessWidget {
  const _TabNavItem({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  final QtIcon icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = active ? QtColors.blue600 : QtColors.inkTertiary;
    return Semantics(
      button: true,
      selected: active,
      label: label,
      child: InkResponse(
        onTap: onTap,
        radius: 28,
        child: SizedBox(
          height: 52,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              QtSvgIcon(icon, size: 22, color: color),
              const SizedBox(height: 3),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: active ? FontWeight.w700 : FontWeight.w600,
                  color: color,
                  height: 1.1,
                ),
              ),
              const SizedBox(height: 3),
              AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                width: active ? 14 : 0,
                height: 3,
                decoration: BoxDecoration(
                  color: QtColors.blue500,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Center AI Orb quick-launcher bottom sheet (Voice / Text / Quick Prompts / Welcome).
Future<void> showQtAiLauncherSheet({
  required BuildContext context,
  required VoidCallback onVoiceTap,
  required VoidCallback onChatTap,
  required void Function(String prompt) onQuickPromptTap,
  required VoidCallback onWelcomeTap,
}) {
  const quickPrompts = <(String, String)>[
    (
      '“下个月去冲绳 4 天，预算 8000，不想早起”',
      '下个月想和对象去冲绳玩 4 天，预算 8000，不想早起想看海喝咖啡',
    ),
    (
      '“和朋友去阿勒泰 5 天，看禾木晨雾和雪山”',
      '想和朋友去阿勒泰玩 5 天，预算 9000，想看禾木晨雾和喀纳斯蓝水',
    ),
  ];

  return showQtBottomSheet<void>(
    context: context,
    title: '晴羽 AI · 开始新行程',
    builder: (sheetCtx) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: _LauncherFeatureCard(
                  icon: QtIcon.mic,
                  title: '语音直说',
                  subtitle: '开口说想法，实时转写并识别偏好',
                  primary: true,
                  onTap: () {
                    Navigator.of(sheetCtx).pop();
                    onVoiceTap();
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _LauncherFeatureCard(
                  icon: QtIcon.keyboard,
                  title: '文字对话',
                  subtitle: '多轮聊目的地、天数与预算细节',
                  primary: false,
                  onTap: () {
                    Navigator.of(sheetCtx).pop();
                    onChatTap();
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Text(
            '快捷灵感一句话',
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: QtColors.inkSub,
            ),
          ),
          const SizedBox(height: 8),
          for (final (display, fullPrompt) in quickPrompts) ...[
            Material(
              color: QtColors.blue50,
              borderRadius: BorderRadius.circular(14),
              child: InkWell(
                onTap: () {
                  Navigator.of(sheetCtx).pop();
                  onQuickPromptTap(fullPrompt);
                },
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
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
                          style: const TextStyle(fontSize: 13, color: QtColors.ink),
                        ),
                      ),
                      const SizedBox(width: 8),
                      const QtSvgIcon(QtIcon.arrowRight, size: 15, color: QtColors.blue500),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
          ],
          const SizedBox(height: 4),
          QtSecondaryCta(
            icon: QtIcon.birdSm,
            label: '前往欢迎灵感首屏',
            height: 44,
            fontSize: 13.5,
            onPressed: () {
              Navigator.of(sheetCtx).pop();
              onWelcomeTap();
            },
          ),
        ],
      );
    },
  );
}

class _LauncherFeatureCard extends StatelessWidget {
  const _LauncherFeatureCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.primary,
    required this.onTap,
  });

  final QtIcon icon;
  final String title;
  final String subtitle;
  final bool primary;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: title,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: primary
              ? const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF5BBBF9), Color(0xFF2C96EA)],
                )
              : const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFFFFFFFF), Color(0xFFEFF7FE)],
                ),
          borderRadius: BorderRadius.circular(18),
          border: primary ? null : Border.all(color: QtColors.blue200, width: 1.5),
          boxShadow: primary
              ? const [
                  BoxShadow(
                    color: Color(0x8F38A3F1),
                    blurRadius: 26,
                    spreadRadius: -10,
                    offset: Offset(0, 12),
                  ),
                ]
              : const [
                  BoxShadow(
                    color: Color(0x381F87D8),
                    blurRadius: 20,
                    spreadRadius: -12,
                    offset: Offset(0, 8),
                  ),
                ],
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(18),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(18),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(13, 15, 13, 15),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: primary ? const Color(0x38FFFFFF) : QtColors.blue100,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    alignment: Alignment.center,
                    child: QtSvgIcon(
                      icon,
                      size: 20,
                      color: primary ? Colors.white : QtColors.blue600,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: primary ? Colors.white : QtColors.ink,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 11.5,
                      height: 1.4,
                      color: primary ? const Color(0xD9FFFFFF) : QtColors.inkSub,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
