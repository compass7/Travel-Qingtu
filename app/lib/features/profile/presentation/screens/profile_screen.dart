import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:qingtu_app/core/network/app_error.dart';
import 'package:qingtu_app/core/theme/qt_colors.dart';
import 'package:qingtu_app/core/widgets/qt_bottom_tab_bar.dart';
import 'package:qingtu_app/core/widgets/qt_common_widgets.dart';
import 'package:qingtu_app/core/widgets/qt_destination_cover.dart';
import 'package:qingtu_app/core/widgets/qt_icons.dart';
import 'package:qingtu_app/core/widgets/qt_legal_sheet.dart';
import 'package:qingtu_app/features/assistant/domain/intent_models.dart';
import 'package:qingtu_app/features/assistant/presentation/providers/assistant_providers.dart';
import 'package:qingtu_app/features/auth/domain/auth_models.dart';
import 'package:qingtu_app/features/auth/presentation/providers/auth_providers.dart';
import 'package:qingtu_app/features/profile/domain/profile_models.dart';
import 'package:qingtu_app/features/profile/presentation/providers/profile_providers.dart';
import 'package:qingtu_app/features/profile/presentation/widgets/profile_sheets.dart';
import 'package:qingtu_app/features/trips/presentation/providers/trip_providers.dart';
import 'package:qingtu_app/features/trips/presentation/widgets/trip_sheets.dart';

const _rhythmOptions = <String>['松弛慢游', '张弛有度', '高效打卡'];

/// Page 09/10: Complete Profile Center (/profile).
/// Features dual-state account hero, persistent travel preferences, inspiration management,
/// AI quota visualizer, privacy/mic permissions, logout, and DELETE /v1/me account purge.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  void _showSnack(BuildContext context, String message, {SnackBarAction? action}) {
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          action: action,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 3),
        ),
      );
  }

  Future<void> _exportLatestTrip(BuildContext context, WidgetRef ref) async {
    final trips = ref.read(tripListProvider).value ?? const [];
    if (trips.isEmpty) {
      _showSnack(context, '还没有已保存的行程，先定制一份吧');
      return;
    }
    final latestId = trips.first.id;
    try {
      final detail = await ref.read(tripRepositoryProvider).getTrip(latestId);
      var text = buildFallbackExportText(detail);
      try {
        final serverText = await ref.read(tripRepositoryProvider).exportTripText(latestId);
        if (serverText.trim().isNotEmpty) text = serverText;
      } on AppError {
        // Fallback to local formatted itinerary text.
      }
      if (!context.mounted) return;
      await showShareTripSheet(
        context: context,
        exportText: text,
        onCopy: () {
          unawaited(Clipboard.setData(ClipboardData(text: text)));
          if (context.mounted) _showSnack(context, '完整行程文本已复制到剪贴板');
        },
      );
    } on AppError catch (err) {
      if (context.mounted) _showSnack(context, err.message);
    }
  }

  void _applyInspiration(
    BuildContext context,
    WidgetRef ref,
    SavedInspiration fav,
    UserTravelPrefs prefs,
  ) {
    ref.read(draftIntentProvider.notifier).applyIntent(
          TravelIntent(
            destination: fav.destination,
            daysCount: fav.daysCount,
            budget: fav.budget,
            companions: fav.companions,
            rhythm: prefs.defaultRhythm,
            styles: fav.styles,
            constraints: prefs.defaultHabits,
            rawInput: fav.tagline,
          ),
        );
    _showSnack(context, '已套用收藏灵感「${fav.destination}」，可直接微调生成');
    unawaited(context.push('/assistant/confirm'));
  }

  Future<void> _handleEditProfile(
    BuildContext context,
    WidgetRef ref,
    AuthSession session,
  ) async {
    final result = await showEditProfileSheet(
      context,
      currentNickname: session.nickname,
      currentAvatarPreset: session.avatarPreset,
    );
    if (result == null || !context.mounted) return;
    final (nickname, avatarPreset) = result;
    try {
      await ref
          .read(authControllerProvider.notifier)
          .updateProfile(nickname: nickname, avatarPreset: avatarPreset);
      if (context.mounted) _showSnack(context, '个人资料已更新');
    } on AppError catch (err) {
      if (context.mounted) _showSnack(context, err.message);
    }
  }

  Future<void> _handleAddCustomHabit(BuildContext context, WidgetRef ref) async {
    final added = await showAddHabitSheet(context);
    if (added == null || !context.mounted) return;
    ref.read(profilePrefsProvider.notifier).addCustomHabit(added);
    _showSnack(context, '已添加常驻习惯「$added」');
  }

  Future<void> _handlePickHomeCity(
    BuildContext context,
    WidgetRef ref,
    String current,
  ) async {
    final picked = await showOptionPickerSheet(
      context,
      title: '选择常驻出发城市',
      options: kHomeCityOptions,
      selected: current,
    );
    if (picked == null || !context.mounted) return;
    ref.read(profilePrefsProvider.notifier).setHomeCity(picked);
    _showSnack(context, '常驻出发城市已设为「$picked」');
  }

  Future<void> _handlePickBudgetTier(
    BuildContext context,
    WidgetRef ref,
    String current,
  ) async {
    final picked = await showOptionPickerSheet(
      context,
      title: '选择常用预算档位',
      options: kBudgetTierOptions,
      selected: current,
    );
    if (picked == null || !context.mounted) return;
    ref.read(profilePrefsProvider.notifier).setBudgetTier(picked);
    _showSnack(context, '常用预算档位已设为「$picked」');
  }

  Future<void> _handleMicPermissionTap(BuildContext context) async {
    try {
      final status = await Permission.microphone.status;
      if (!context.mounted) return;
      if (status.isGranted) {
        _showSnack(context, '麦克风权限已开启 · 录音仅内存流式转写，绝不落盘');
      } else {
        final next = await Permission.microphone.request();
        if (!context.mounted) return;
        if (next.isGranted) {
          _showSnack(context, '已授予麦克风权限，可随时语音定制行程');
        } else {
          _showSnack(context, '尚未授予麦克风权限，可在系统设置中开启或使用文字定制');
        }
      }
    } on MissingPluginException {
      if (context.mounted) {
        _showSnack(context, '语音仅在内存实时流式转写，绝不保存录音文件');
      }
    }
  }

  Future<void> _handleLogout(BuildContext context, WidgetRef ref) async {
    final confirmed = await showQtBottomSheet<bool>(
      context: context,
      title: '退出当前登录',
      builder: (sheetCtx) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              '退出后可切换其他手机号或以游客身份体验，云端已同步的行程不会丢失。',
              style: TextStyle(fontSize: 13.5, height: 1.55, color: QtColors.inkSub),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: QtSecondaryCta(
                    label: '取消',
                    height: 46,
                    fontSize: 14,
                    onPressed: () => Navigator.of(sheetCtx).pop(false),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: QtPrimaryCta(
                    label: '确认退出',
                    height: 46,
                    fontSize: 14,
                    onPressed: () => Navigator.of(sheetCtx).pop(true),
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
    if (!(confirmed ?? false) || !context.mounted) return;
    await ref.read(authControllerProvider.notifier).logout();
    if (!context.mounted) return;
    _showSnack(context, '已退出登录');
    context.go('/login');
  }

  Future<void> _handleDeleteAccount(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDeleteAccountSheet(context);
    if (!confirmed || !context.mounted) return;
    try {
      await ref.read(authControllerProvider.notifier).deleteAccount();
      ref.read(profilePrefsProvider.notifier).resetAll();
      ref.read(savedInspirationsProvider.notifier).resetAll();
      if (!context.mounted) return;
      _showSnack(context, '账号及所有个人数据已永久清除');
      context.go('/login');
    } on AppError catch (err) {
      if (context.mounted) _showSnack(context, err.message);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final trips = ref.watch(tripListProvider).value ?? const [];
    final prefs = ref.watch(profilePrefsProvider);
    final session = ref.watch(authControllerProvider);
    final visibleInspirations = ref.watch(savedInspirationsProvider);
    final quotaSummary = ref.watch(dailyQuotaSummaryProvider).value ?? kDefaultQuotaSummary;
    final genQuota = quotaSummary.findKind('generate');
    final editQuota = quotaSummary.findKind('ai_edit');
    final totalDays = trips.fold<int>(0, (sum, t) => sum + t.daysCount);

    return Scaffold(
      backgroundColor: QtColors.canvas,
      body: Stack(
        children: [
          Column(
            children: [
              // Matching Home Header with Dynamic Auth Sync Status Pill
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
                                '晴途 · 个人空间',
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
                            '我的',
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
                      Semantics(
                        button: true,
                        label: session.isAuthenticated ? '云端已同步' : '游客模式，去登录',
                        child: InkWell(
                          onTap: session.isAuthenticated
                              ? () => unawaited(_handleEditProfile(context, ref, session))
                              : () => unawaited(context.push('/login?from=profile')),
                          borderRadius: BorderRadius.circular(999),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: session.isAuthenticated
                                  ? QtColors.blue100
                                  : QtColors.foodBg,
                              borderRadius: BorderRadius.circular(999),
                              border: session.isAuthenticated
                                  ? null
                                  : Border.all(color: const Color(0xFFF6D8B3)),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (session.isAuthenticated) ...[
                                  Container(
                                    width: 6,
                                    height: 6,
                                    decoration: const BoxDecoration(
                                      color: QtColors.success,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 5),
                                ],
                                Text(
                                  session.isAuthenticated ? '云端已同步' : '游客模式 · 去登录',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                    color: session.isAuthenticated
                                        ? QtColors.blue700
                                        : QtColors.warning,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 118),
                  children: [
                    // 1. Dual-State Traveler Hero Card
                    _TravelerHeroCard(
                      session: session,
                      defaultRhythm: prefs.defaultRhythm,
                      tripsCount: trips.length,
                      inspirationsCount: visibleInspirations.length,
                      totalDays: totalDays,
                      onTripsTap: () => context.go('/'),
                      onLoginTap: () => unawaited(context.push('/login?from=profile')),
                      onEditTap: () => unawaited(_handleEditProfile(context, ref, session)),
                    ),
                    const SizedBox(height: 14),

                    // 2. Persistent Default Preferences Card
                    QtCard(
                      padding: const EdgeInsets.fromLTRB(15, 14, 15, 14),
                      radius: 18,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 24,
                                    height: 24,
                                    decoration: BoxDecoration(
                                      color: QtColors.blue50,
                                      borderRadius: BorderRadius.circular(7),
                                    ),
                                    alignment: Alignment.center,
                                    child: const QtSvgIcon(
                                      QtIcon.sliders,
                                      size: 14,
                                      color: QtColors.blue600,
                                    ),
                                  ),
                                  const SizedBox(width: 7),
                                  const Text(
                                    '我的常驻出行偏好',
                                    style: TextStyle(
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w700,
                                      color: QtColors.ink,
                                    ),
                                  ),
                                ],
                              ),
                              const Text(
                                '新建行程自动带入',
                                style: TextStyle(fontSize: 12, color: QtColors.inkTertiary),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Container(
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: QtColors.surfaceSoft,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: QtColors.border),
                            ),
                            child: Row(
                              children: [
                                for (final r in _rhythmOptions)
                                  Expanded(
                                    child: GestureDetector(
                                      onTap: () {
                                        ref.read(profilePrefsProvider.notifier).setRhythm(r);
                                        _showSnack(context, '默认行程节奏已设为「$r」');
                                      },
                                      child: AnimatedContainer(
                                        duration: const Duration(milliseconds: 160),
                                        padding: const EdgeInsets.symmetric(vertical: 8),
                                        decoration: BoxDecoration(
                                          color: prefs.defaultRhythm == r
                                              ? QtColors.surface
                                              : Colors.transparent,
                                          borderRadius: BorderRadius.circular(9),
                                          boxShadow: prefs.defaultRhythm == r
                                              ? const [
                                                  BoxShadow(
                                                    color: Color(0x1F1F87D8),
                                                    blurRadius: 10,
                                                    offset: Offset(0, 3),
                                                  ),
                                                ]
                                              : null,
                                        ),
                                        alignment: Alignment.center,
                                        child: Text(
                                          r,
                                          style: TextStyle(
                                            fontSize: 12.5,
                                            fontWeight: prefs.defaultRhythm == r
                                                ? FontWeight.w700
                                                : FontWeight.w500,
                                            color: prefs.defaultRhythm == r
                                                ? QtColors.blue600
                                                : QtColors.inkSub,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              for (final habit in prefs.allAvailableHabits)
                                QtChip(
                                  label: habit,
                                  selected: prefs.defaultHabits.contains(habit),
                                  onTap: () =>
                                      ref.read(profilePrefsProvider.notifier).toggleHabit(habit),
                                ),
                              QtChip(
                                label: '+ 自定义',
                                selected: false,
                                onTap: () => unawaited(_handleAddCustomHabit(context, ref)),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: _CompactPrefPill(
                                  label: '常驻出发',
                                  value: prefs.homeCity,
                                  onTap: () => unawaited(
                                    _handlePickHomeCity(context, ref, prefs.homeCity),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: _CompactPrefPill(
                                  label: '常用预算',
                                  value: prefs.budgetTier,
                                  onTap: () => unawaited(
                                    _handlePickBudgetTier(context, ref, prefs.budgetTier),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),

                    // 3. Saved Inspirations List with Remove & Empty State
                    Padding(
                      padding: const EdgeInsets.fromLTRB(2, 0, 2, 10),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            '收藏的灵感路线',
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              color: QtColors.inkSub,
                            ),
                          ),
                          QtNavTextButton(
                            label: '探索更多',
                            fontSize: 12,
                            onTap: () => context.go('/welcome'),
                          ),
                        ],
                      ),
                    ),
                    if (visibleInspirations.isEmpty)
                      QtCard(
                        radius: 18,
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
                        child: Column(
                          children: [
                            const QtSvgIcon(QtIcon.bookmark, size: 24, color: QtColors.blue400),
                            const SizedBox(height: 8),
                            const Text(
                              '还没有收藏灵感路线',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: QtColors.ink,
                              ),
                            ),
                            const SizedBox(height: 4),
                            const Text(
                              '可以恢复默认精选灵感或去欢迎页探索',
                              style: TextStyle(fontSize: 12, color: QtColors.inkTertiary),
                            ),
                            const SizedBox(height: 10),
                            QtNavTextButton(
                              label: '恢复默认灵感',
                              onTap: () => unawaited(
                                ref.read(savedInspirationsProvider.notifier).restoreDefaults(),
                              ),
                            ),
                          ],
                        ),
                      )
                    else
                      for (final fav in visibleInspirations) ...[
                        _InspirationCard(
                          inspiration: fav,
                          onTap: () => _applyInspiration(context, ref, fav, prefs),
                          onRemove: () {
                            unawaited(
                              ref.read(savedInspirationsProvider.notifier).removeById(fav.id),
                            );
                            _showSnack(
                              context,
                              '已移除收藏「${fav.destination}」',
                              action: SnackBarAction(
                                label: '撤销',
                                onPressed: () => unawaited(
                                  ref.read(savedInspirationsProvider.notifier).restoreOne(fav),
                                ),
                              ),
                            );
                          },
                        ),
                        const SizedBox(height: 10),
                      ],
                    const SizedBox(height: 4),

                    // 4. Group A: AI Quota & Travel Tools
                    _ProfileMenuCard(
                      children: [
                        _ProfileMenuRow(
                          icon: QtIcon.sparkle,
                          title: '每日 AI 免费额度',
                          subtitle:
                              '行程生成 ${genQuota?.remaining ?? 5}/${genQuota?.limit ?? 5} 次 · 追问微调 ${editQuota?.remaining ?? 30}/${editQuota?.limit ?? 30} 次',
                          trailingText: (genQuota?.remaining ?? 5) > 0 ? '剩余充足' : '今日已满',
                          trailingAccent: (genQuota?.remaining ?? 5) > 0,
                          onTap: () => unawaited(
                            showQuotaDetailSheet(context, summary: quotaSummary),
                          ),
                        ),
                        const Divider(height: 1, color: QtColors.border),
                        _ProfileMenuRow(
                          icon: QtIcon.download,
                          title: '导出最新行程文本',
                          subtitle: '一键复制或保存离线清单',
                          onTap: () => unawaited(_exportLatestTrip(context, ref)),
                        ),
                        const Divider(height: 1, color: QtColors.border),
                        _ProfileMenuRow(
                          icon: QtIcon.birdSm,
                          title: '查看品牌欢迎灵感页',
                          subtitle: '重新体验「晴途 · 自由飞翔」首屏',
                          onTap: () => context.go('/welcome'),
                        ),
                        const Divider(height: 1, color: QtColors.border),
                        _ProfileMenuRow(
                          icon: QtIcon.play,
                          title: '重温「晴羽启航」开屏动效',
                          subtitle: '再次观看单线条飞鸟首次入场动画',
                          onTap: () => unawaited(context.push('/splash?replay=1')),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // 5. Group B: Settings, Privacy Compliance & Account Lifecycle
                    _ProfileMenuCard(
                      children: [
                        _ProfileMenuRow(
                          icon: QtIcon.mic,
                          title: '语音与麦克风权限',
                          subtitle: '音频仅内存实时流式转写，绝不落盘',
                          trailingText: '隐私保护',
                          onTap: () => unawaited(_handleMicPermissionTap(context)),
                        ),
                        const Divider(height: 1, color: QtColors.border),
                        _ProfileMenuRow(
                          icon: QtIcon.shield,
                          title: '用户协议与隐私政策',
                          subtitle: '数据最小化与个人信息保护说明',
                          onTap: () => unawaited(
                            showQtLegalSheet(context, kind: QtLegalDocKind.privacy),
                          ),
                        ),
                        const Divider(height: 1, color: QtColors.border),
                        _ProfileMenuRow(
                          icon: QtIcon.info,
                          title: '关于晴途 QingTu',
                          subtitle: '说一句话，AI 为你定制专属旅程',
                          trailingText: 'v0.1.0',
                          onTap: () => unawaited(showAboutQingTuSheet(context)),
                        ),
                        if (session.isAuthenticated) ...[
                          const Divider(height: 1, color: QtColors.border),
                          _ProfileMenuRow(
                            icon: QtIcon.logout,
                            title: '退出当前登录',
                            subtitle: '退出后可切换手机号或游客体验',
                            onTap: () => unawaited(_handleLogout(context, ref)),
                          ),
                        ],
                        const Divider(height: 1, color: QtColors.border),
                        _ProfileMenuRow(
                          icon: QtIcon.trash,
                          title: '注销账号并清除数据',
                          subtitle: '永久清除云端所有行程与个人偏好',
                          destructive: true,
                          onTap: () => unawaited(_handleDeleteAccount(context, ref)),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),

          // Shared 3-Tab Bottom Navigation Bar
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: QtBottomTabBar(
              activeTab: QtMainTab.profile,
              onTripsTap: () => context.go('/'),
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
              onProfileTap: () {},
            ),
          ),
        ],
      ),
    );
  }
}

class _TravelerHeroCard extends StatelessWidget {
  const _TravelerHeroCard({
    required this.session,
    required this.defaultRhythm,
    required this.tripsCount,
    required this.inspirationsCount,
    required this.totalDays,
    required this.onTripsTap,
    required this.onLoginTap,
    required this.onEditTap,
  });

  final AuthSession session;
  final String defaultRhythm;
  final int tripsCount;
  final int inspirationsCount;
  final int totalDays;
  final VoidCallback onTripsTap;
  final VoidCallback onLoginTap;
  final VoidCallback onEditTap;

  @override
  Widget build(BuildContext context) {
    final preset = kAvatarPresets.firstWhere(
      (p) => p.id == session.avatarPreset,
      orElse: () => kAvatarPresets.first,
    );
    final isAuthed = session.isAuthenticated;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          stops: [0.0, 0.58, 1.0],
          colors: [Color(0xFFE8F5FF), Color(0xFFF4FAFF), Color(0xFFFFFFFF)],
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: QtColors.blue200),
        boxShadow: QtColors.cardShadow,
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(17),
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(preset.startHex), Color(preset.endHex)],
                  ),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x8538A3F1),
                      blurRadius: 22,
                      spreadRadius: -8,
                      offset: Offset(0, 10),
                    ),
                  ],
                ),
                alignment: Alignment.center,
                child: const QtSvgIcon(
                  QtIcon.birdPlane,
                  size: 32,
                  color: Colors.white,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isAuthed ? session.nickname : '晴途游客',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: QtColors.ink,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      isAuthed
                          ? '${session.maskedAccount ?? '云端已绑定'} · 偏爱「$defaultRhythm」'
                          : '登录即可多端云端同步行程与出行偏好',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: QtColors.inkSub,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              if (isAuthed)
                Semantics(
                  button: true,
                  label: '编辑个人资料',
                  child: Material(
                    color: const Color(0xD9FFFFFF),
                    borderRadius: BorderRadius.circular(12),
                    child: InkWell(
                      onTap: onEditTap,
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: QtColors.blue100),
                        ),
                        alignment: Alignment.center,
                        child: const QtSvgIcon(
                          QtIcon.edit,
                          size: 16,
                          color: QtColors.blue600,
                        ),
                      ),
                    ),
                  ),
                )
              else
                Semantics(
                  button: true,
                  label: '去登录',
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: QtColors.primaryGradient,
                      borderRadius: BorderRadius.circular(999),
                      boxShadow: QtColors.floatShadow,
                    ),
                    child: Material(
                      color: Colors.transparent,
                      borderRadius: BorderRadius.circular(999),
                      child: InkWell(
                        onTap: onLoginTap,
                        borderRadius: BorderRadius.circular(999),
                        child: const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                          child: Text(
                            '去登录 →',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _ProfileStatTile(
                  value: '$tripsCount',
                  label: '已定制行程',
                  onTap: onTripsTap,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _ProfileStatTile(
                  value: '$inspirationsCount',
                  label: '收藏灵感',
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _ProfileStatTile(
                  value: '$totalDays天',
                  label: '累计规划',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CompactPrefPill extends StatelessWidget {
  const _CompactPrefPill({
    required this.label,
    required this.value,
    required this.onTap,
  });

  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '$label $value',
      child: Material(
        color: QtColors.surfaceSoft,
        borderRadius: BorderRadius.circular(11),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(11),
          child: Container(
            constraints: const BoxConstraints(minHeight: 40),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(11),
              border: Border.all(color: QtColors.border),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  label,
                  style: const TextStyle(fontSize: 12, color: QtColors.inkSub),
                ),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: QtColors.ink,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ProfileMenuCard extends StatelessWidget {
  const _ProfileMenuCard({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: QtColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: QtColors.border),
        boxShadow: const [
          BoxShadow(
            color: Color(0x141F87D8),
            blurRadius: 16,
            spreadRadius: -8,
            offset: Offset(0, 4),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(children: children),
    );
  }
}

class _ProfileStatTile extends StatelessWidget {
  const _ProfileStatTile({
    required this.value,
    required this.label,
    this.onTap,
  });

  final String value;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final child = Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xE6FFFFFF),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: QtColors.blue100),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: QtColors.blue600,
              height: 1.15,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 11.5, color: QtColors.inkSub),
          ),
        ],
      ),
    );

    if (onTap == null) return child;
    return Semantics(
      button: true,
      label: '$label $value',
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(13),
        child: child,
      ),
    );
  }
}

class _InspirationCard extends StatelessWidget {
  const _InspirationCard({
    required this.inspiration,
    required this.onTap,
    required this.onRemove,
  });

  final SavedInspiration inspiration;
  final VoidCallback onTap;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '套用收藏灵感 ${inspiration.destination}',
      child: Material(
        color: QtColors.surface,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: QtColors.border),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x141F87D8),
                  blurRadius: 16,
                  spreadRadius: -6,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: SizedBox(
                    width: 54,
                    height: 54,
                    child: QtDestinationCover.thumb(
                      destination: inspiration.destination,
                      imageUrl: inspiration.thumbImageUrl ?? inspiration.coverImageUrl,
                      fallbackAssetKey: inspiration.artKey,
                    ),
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
                              inspiration.destination,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 15.5,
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
                              '${inspiration.daysCount}天',
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: QtColors.blue600,
                              ),
                            ),
                          ),
                          Semantics(
                            button: true,
                            label: '移除收藏 ${inspiration.destination}',
                            child: InkWell(
                              onTap: onRemove,
                              borderRadius: BorderRadius.circular(8),
                              child: const Padding(
                                padding: EdgeInsets.all(6),
                                child: QtSvgIcon(
                                  QtIcon.close,
                                  size: 13,
                                  color: QtColors.inkTertiary,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        inspiration.tagline,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12.5, color: QtColors.inkSub),
                      ),
                      const SizedBox(height: 5),
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              '${inspiration.rhythm} · 约 ¥${formatYen(inspiration.budget)} · ',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: QtColors.inkTertiary,
                              ),
                            ),
                          ),
                          const Text(
                            '一键套用 →',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: QtColors.blue600,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ProfileMenuRow extends StatelessWidget {
  const _ProfileMenuRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.trailingText,
    this.trailingAccent = false,
    this.destructive = false,
  });

  final QtIcon icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final String? trailingText;
  final bool trailingAccent;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final iconBg = destructive ? QtColors.dangerBg : QtColors.blue50;
    final iconFg = destructive ? QtColors.danger : QtColors.blue600;
    final titleColor = destructive ? QtColors.danger : QtColors.ink;

    return Semantics(
      button: true,
      label: title,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
          child: Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(9),
                ),
                alignment: Alignment.center,
                child: QtSvgIcon(icon, size: 17, color: iconFg),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: titleColor,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: QtColors.inkTertiary,
                      ),
                    ),
                  ],
                ),
              ),
              if (trailingText != null) ...[
                Text(
                  trailingText!,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: trailingAccent ? FontWeight.w600 : FontWeight.w500,
                    color: trailingAccent ? QtColors.blue600 : QtColors.inkTertiary,
                  ),
                ),
                const SizedBox(width: 4),
              ],
              const QtSvgIcon(QtIcon.chevronRight, size: 15, color: QtColors.inkTertiary),
            ],
          ),
        ),
      ),
    );
  }
}
