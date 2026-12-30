import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qingtu_app/core/network/dio_client.dart';
import 'package:qingtu_app/core/theme/qt_colors.dart';
import 'package:qingtu_app/features/auth/domain/auth_models.dart';
import 'package:qingtu_app/features/auth/presentation/providers/auth_providers.dart';
import 'package:qingtu_app/features/onboarding/presentation/widgets/bird_stroke_painter.dart';
import 'package:qingtu_app/features/profile/presentation/providers/profile_providers.dart';

/// Page 00: First-Launch Brand Opening Motion Screen (/splash).
/// Orchestrates a 2.2s 4-stage "晴羽启航" animation while warming up local auth & prefs.
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({
    this.replay = false,
    this.demo = false,
    this.disableAutoNavigate = false,
    super.key,
  });

  /// When true (launched from Profile), always plays the full 2.2s sequence and pops back.
  final bool replay;

  /// When true (launched from Dev Workbench), always plays the full 2.2s sequence and advances to /login.
  final bool demo;

  /// Disables timed navigation (used in deterministic Golden snapshot tests).
  final bool disableAutoNavigate;

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with TickerProviderStateMixin {
  late final AnimationController _entryCtrl;
  late final AnimationController _floatCtrl;
  Timer? _navTimer;

  bool _started = false;
  bool _navigated = false;
  bool _showSkip = false;
  String? _resolvedTargetRoute;

  @override
  void initState() {
    super.initState();
    _entryCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1900),
    );
    _floatCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;

    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (reduceMotion) {
      _entryCtrl.value = 1.0;
      _showSkip = true;
    } else {
      _entryCtrl.forward();
      _floatCtrl.repeat(reverse: true);
    }

    if (!widget.disableAutoNavigate) {
      unawaited(_bootstrapAndSchedule(reduceMotion: reduceMotion));
    } else {
      _entryCtrl.value = 1.0;
      _showSkip = true;
    }
  }

  Future<void> _bootstrapAndSchedule({required bool reduceMotion}) async {
    // Reveal "跳过" button smoothly after 600ms
    Future<void>.delayed(const Duration(milliseconds: 600), () {
      if (mounted && !_showSkip) {
        setState(() => _showSkip = true);
      }
    });

    final storage = ref.read(tokenStorageProvider);
    var session = const AuthSession.unauthenticated();
    var seenOnboarding = false;
    var playedSplash = false;

    try {
      final results = await Future.wait<Object?>([
        ref.read(authControllerProvider.notifier).hydrateSession(),
        ref.read(profilePrefsProvider.notifier).hydrateFromStorage(),
        storage.hasSeenOnboarding(),
        storage.hasPlayedSplash(),
        ref.read(savedInspirationsProvider.notifier).hydrateFromCloud(),
      ]).timeout(const Duration(milliseconds: 1800));
      session = results[0] as AuthSession? ?? const AuthSession.unauthenticated();
      seenOnboarding = results[2] as bool? ?? false;
      playedSplash = results[3] as bool? ?? false;
    } on Object {
      // Fallback safely to first-launch login route if secure storage times out or errors.
      session = const AuthSession.unauthenticated();
    }

    final targetRoute = widget.replay
        ? '/profile'
        : widget.demo
            ? '/login'
            : !session.hasSession
                ? '/login'
                : (seenOnboarding ? '/' : '/welcome');
    _resolvedTargetRoute = targetRoute;

    if (!widget.replay && !widget.demo) {
      try {
        await storage.markSplashPlayed();
      } on Object {
        // Non-fatal persistence miss on startup.
      }
    }

    // Returning signed-in users get a brisk 600ms transition; first launch / replay / demo gets full 2.2s.
    final isReturningFastPath =
        !widget.replay && !widget.demo && playedSplash && session.hasSession;
    final delayMs = reduceMotion
        ? 600
        : isReturningFastPath
            ? 650
            : 2200;

    _navTimer?.cancel();
    _navTimer = Timer(Duration(milliseconds: delayMs), _navigateNext);
  }

  void _navigateNext() {
    if (!mounted || _navigated) return;
    _navigated = true;
    _navTimer?.cancel();

    if (widget.replay) {
      if (context.canPop()) {
        context.pop();
      } else {
        context.go('/profile');
      }
      return;
    }

    final route = _resolvedTargetRoute ?? '/login';
    context.go(route);
  }

  @override
  void dispose() {
    _navTimer?.cancel();
    _entryCtrl.dispose();
    _floatCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final haloScale = CurvedAnimation(
      parent: _entryCtrl,
      curve: const Interval(0, 0.35, curve: Curves.easeOutCubic),
    );
    final strokeAnim = CurvedAnimation(
      parent: _entryCtrl,
      curve: const Interval(0.14, 0.68, curve: Curves.easeInOutCubic),
    );
    final ringAnim = CurvedAnimation(
      parent: _entryCtrl,
      curve: const Interval(0.32, 0.86, curve: Curves.easeOutCubic),
    );
    final brandTitleAnim = CurvedAnimation(
      parent: _entryCtrl,
      curve: const Interval(0.50, 0.82, curve: Curves.easeOutCubic),
    );
    final sloganAnim = CurvedAnimation(
      parent: _entryCtrl,
      curve: const Interval(0.60, 0.94, curve: Curves.easeOutCubic),
    );

    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(0, -0.22),
            radius: 1.05,
            colors: [
              Color(0xFFDFF1FF),
              Color(0xFFF1F8FF),
              Color(0xFFFFFFFF),
            ],
            stops: [0.0, 0.52, 1.0],
          ),
        ),
        child: SafeArea(
          child: AnimatedBuilder(
            animation: Listenable.merge([_entryCtrl, _floatCtrl]),
            builder: (context, _) {
              final floatOffset = math.sin(_floatCtrl.value * math.pi) * -6.0;
              final floatTilt = math.sin(_floatCtrl.value * math.pi) * -0.03;

              return Stack(
                children: [
                  // Soft drifting sky cloud glows
                  Positioned(
                    top: 110,
                    left: -34 + (haloScale.value * 18),
                    child: Opacity(
                      opacity: (haloScale.value * 0.7).clamp(0.0, 1.0),
                      child: Container(
                        width: 190,
                        height: 68,
                        decoration: BoxDecoration(
                          color: const Color(0xB8FFFFFF),
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 210,
                    right: -28 + (haloScale.value * 14),
                    child: Opacity(
                      opacity: (haloScale.value * 0.6).clamp(0.0, 1.0),
                      child: Container(
                        width: 156,
                        height: 54,
                        decoration: BoxDecoration(
                          color: const Color(0xA6FFFFFF),
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                    ),
                  ),

                  // Top-right Skip Pill (44x44 accessible tap area)
                  Positioned(
                    top: 8,
                    right: 16,
                    child: AnimatedOpacity(
                      opacity: _showSkip ? 1.0 : 0.0,
                      duration: const Duration(milliseconds: 260),
                      child: Semantics(
                        button: true,
                        label: widget.replay ? '结束预览' : '跳过开屏动效',
                        child: Material(
                          color: const Color(0xD9FFFFFF),
                          borderRadius: BorderRadius.circular(999),
                          child: InkWell(
                            onTap: _navigateNext,
                            borderRadius: BorderRadius.circular(999),
                            child: Container(
                              constraints: const BoxConstraints(
                                minWidth: 64,
                                minHeight: 44,
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(
                                  color: const Color(0x3338A3F1),
                                ),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                widget.replay ? '完成' : '跳过',
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: QtColors.inkSub,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),

                  // Centered Bird Choreography & Brand Lockup
                  Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 28),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SizedBox(
                            width: 176,
                            height: 176,
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                // Ambient glacier-blue radial halo
                                Transform.scale(
                                  scale: 0.72 + (0.28 * haloScale.value),
                                  child: Container(
                                    width: 154,
                                    height: 154,
                                    decoration: const BoxDecoration(
                                      shape: BoxShape.circle,
                                      gradient: RadialGradient(
                                        colors: [
                                          Color(0x4738A3F1),
                                          Color(0x1238A3F1),
                                          Color(0x0038A3F1),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),

                                // Expanding ripple ring
                                if (ringAnim.value > 0 && ringAnim.value < 1)
                                  Transform.scale(
                                    scale: 0.90 + (0.56 * ringAnim.value),
                                    child: Opacity(
                                      opacity: (1.0 - ringAnim.value) * 0.55,
                                      child: Container(
                                        width: 112,
                                        height: 112,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          border: Border.all(
                                            color: QtColors.blue500,
                                            width: 1.6,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),

                                // Soaring monoline white bird squircle badge (Hero-linked to Login/Welcome)
                                Transform.translate(
                                  offset: Offset(0, floatOffset),
                                  child: Transform.rotate(
                                    angle: floatTilt,
                                    child: Hero(
                                      tag: 'qt_brand_bird',
                                      child: Container(
                                        width: 98,
                                        height: 98,
                                        decoration: BoxDecoration(
                                          borderRadius: BorderRadius.circular(28),
                                          gradient: const LinearGradient(
                                            begin: Alignment.topLeft,
                                            end: Alignment.bottomRight,
                                            colors: [
                                              Color(0xFF60BBFA),
                                              Color(0xFF3BA6F3),
                                              Color(0xFF2894E6),
                                            ],
                                          ),
                                          boxShadow: QtColors.floatShadow,
                                        ),
                                        alignment: Alignment.center,
                                        child: CustomPaint(
                                          size: const Size(66, 66),
                                          painter: BirdStrokePainter(
                                            progress: strokeAnim.value,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 18),
                          Transform.translate(
                            offset: Offset(0, 12 * (1 - brandTitleAnim.value)),
                            child: Opacity(
                              opacity: brandTitleAnim.value.clamp(0.0, 1.0),
                              child: const Text(
                                '晴途 QingTu',
                                style: TextStyle(
                                  fontSize: 28,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.5,
                                  color: QtColors.ink,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Transform.translate(
                            offset: Offset(0, 10 * (1 - sloganAnim.value)),
                            child: Opacity(
                              opacity: sloganAnim.value.clamp(0.0, 1.0),
                              child: const Text(
                                '说一句话，自由出发',
                                style: TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w500,
                                  letterSpacing: 1.4,
                                  color: QtColors.inkSub,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Bottom subtle brand caption
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 24,
                    child: Opacity(
                      opacity: sloganAnim.value.clamp(0.0, 1.0),
                      child: const Text(
                        'AI 旅行计划定制助手',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12,
                          color: QtColors.inkTertiary,
                          letterSpacing: 0.6,
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
