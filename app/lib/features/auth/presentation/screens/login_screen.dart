import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qingtu_app/core/network/app_error.dart';
import 'package:qingtu_app/core/network/dio_client.dart';
import 'package:qingtu_app/core/theme/qt_colors.dart';
import 'package:qingtu_app/core/widgets/qt_common_widgets.dart';
import 'package:qingtu_app/core/widgets/qt_icons.dart';
import 'package:qingtu_app/core/widgets/qt_legal_sheet.dart';
import 'package:qingtu_app/features/auth/domain/auth_models.dart';
import 'package:qingtu_app/features/auth/presentation/providers/auth_providers.dart';
import 'package:qingtu_app/features/profile/presentation/providers/profile_providers.dart';
import 'package:qingtu_app/features/trips/presentation/providers/trip_providers.dart';

/// Page 01: Account Login & Registration Screen (/login).
/// Supports phone + 6-digit SMS code, WeChat/Apple quick login, guest trial, and legal consent flow.
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({
    this.fromProfile = false,
    super.key,
  });

  /// True when opened from Profile to upgrade a guest session or switch accounts.
  final bool fromProfile;

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _phoneCtrl = TextEditingController();
  final _codeCtrl = TextEditingController();
  final _termsTap = TapGestureRecognizer();
  final _privacyTap = TapGestureRecognizer();

  Timer? _countdownTimer;
  int _countdownSeconds = 0;
  bool _agreed = false;
  bool _submitting = false;
  bool _sendingCode = false;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _termsTap.onTap = () => unawaited(
          showQtLegalSheet(context, kind: QtLegalDocKind.terms),
        );
    _privacyTap.onTap = () => unawaited(
          showQtLegalSheet(context, kind: QtLegalDocKind.privacy),
        );
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _phoneCtrl.dispose();
    _codeCtrl.dispose();
    _termsTap.dispose();
    _privacyTap.dispose();
    super.dispose();
  }

  void _showSnack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 3),
        ),
      );
  }

  Future<void> _sendSmsCode() async {
    if (_countdownSeconds > 0 || _sendingCode) return;
    final phone = _phoneCtrl.text.trim();
    if (!isValidChinaPhone(phone)) {
      setState(() => _errorText = '请输入正确的 11 位中国大陆手机号');
      return;
    }

    setState(() {
      _sendingCode = true;
      _errorText = null;
    });

    try {
      await ref.read(authControllerProvider.notifier).requestSmsCode(phone);
      if (!mounted) return;
      _startCountdown();
      _showSnack('验证码已发送（演示环境输入任意 6 位数字即可）');
    } on AppError catch (err) {
      if (mounted) setState(() => _errorText = err.message);
    } finally {
      if (mounted) setState(() => _sendingCode = false);
    }
  }

  void _startCountdown() {
    _countdownTimer?.cancel();
    setState(() => _countdownSeconds = 60);
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_countdownSeconds <= 1) {
        timer.cancel();
        setState(() => _countdownSeconds = 0);
      } else {
        setState(() => _countdownSeconds -= 1);
      }
    });
  }

  Future<bool> _ensureLegalConsent() async {
    if (_agreed) return true;
    final confirmed = await showQtBottomSheet<bool>(
      context: context,
      title: '同意协议并继续登录',
      builder: (sheetCtx) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              '为了保障你的账号与行程数据安全，请阅读并同意晴途《用户协议》与《隐私政策》。语音输入仅在内存实时流式转写，绝不落盘存储。',
              style: TextStyle(
                fontSize: 13.5,
                height: 1.6,
                color: QtColors.inkSub,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: QtSecondaryCta(
                    label: '暂不同意',
                    height: 46,
                    fontSize: 14,
                    onPressed: () => Navigator.of(sheetCtx).pop(false),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: QtPrimaryCta(
                    label: '同意并继续',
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
    if (confirmed ?? false) {
      if (mounted) setState(() => _agreed = true);
      return true;
    }
    return false;
  }

  Future<void> _finishNavigation({required String toastMessage}) async {
    if (!mounted) return;
    _showSnack(toastMessage);
    if (widget.fromProfile) {
      if (context.canPop()) {
        context.pop();
      } else {
        context.go('/profile');
      }
      return;
    }

    var seenOnboarding = false;
    try {
      seenOnboarding = await ref.read(tokenStorageProvider).hasSeenOnboarding();
    } on Object {
      seenOnboarding = false;
    }
    if (!mounted) return;
    context.go(seenOnboarding ? '/' : '/welcome');
  }

  Future<void> _submitPhoneLogin() async {
    if (_submitting) return;
    final phone = _phoneCtrl.text.trim();
    final code = _codeCtrl.text.trim();

    if (!isValidChinaPhone(phone)) {
      setState(() => _errorText = '请输入正确的 11 位中国大陆手机号');
      return;
    }
    if (!RegExp(r'^\d{6}$').hasMatch(code)) {
      setState(() => _errorText = '请输入 6 位数字验证码');
      return;
    }
    if (!await _ensureLegalConsent()) return;

    setState(() {
      _submitting = true;
      _errorText = null;
    });

    try {
      await ref
          .read(authControllerProvider.notifier)
          .loginWithPhone(phone: phone, code: code);
      ref.invalidate(tripListProvider);
      unawaited(ref.read(profilePrefsProvider.notifier).hydrateFromCloud());
      unawaited(ref.read(savedInspirationsProvider.notifier).hydrateFromCloud());
      ref.invalidate(dailyQuotaSummaryProvider);
      await _finishNavigation(toastMessage: '登录成功，行程与偏好已同步至云端');
    } on AppError catch (err) {
      if (mounted) setState(() => _errorText = err.message);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  void _handleUnavailableOAuth() {
    _showSnack('暂未开放，请先使用手机号登录');
  }

  Future<void> _continueAsGuest() async {
    if (_submitting) return;
    setState(() {
      _submitting = true;
      _errorText = null;
    });
    try {
      await ref.read(authControllerProvider.notifier).loginAsGuest();
      ref.invalidate(tripListProvider);
      unawaited(ref.read(savedInspirationsProvider.notifier).hydrateFromCloud());
      await _finishNavigation(toastMessage: '已进入游客体验模式，可随时在「我的」登录同步');
    } on AppError catch (err) {
      if (mounted) setState(() => _errorText = err.message);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tripCount = ref.watch(tripListProvider).value?.length ?? 0;
    final phoneReady = isValidChinaPhone(_phoneCtrl.text);

    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(gradient: QtColors.welcomeBgGradient),
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(22, 8, 22, 24),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: (constraints.maxHeight - 32).clamp(0.0, double.infinity),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Top Bar: Back (fromProfile) or "先逛逛" guest trial
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              if (widget.fromProfile)
                                QtNavIconButton(
                                  icon: QtIcon.back,
                                  semanticLabel: '返回我的页面',
                                  onTap: () {
                                    if (context.canPop()) {
                                      context.pop();
                                    } else {
                                      context.go('/profile');
                                    }
                                  },
                                )
                              else
                                const SizedBox(width: 44, height: 44),
                              if (!widget.fromProfile)
                                QtNavTextButton(
                                  label: '先逛逛',
                                  onTap: _submitting ? () {} : () => unawaited(_continueAsGuest()),
                                ),
                            ],
                          ),
                          const SizedBox(height: 16),

                          // Brand Header with Hero bird icon from Splash (centered)
                          Center(
                            child: Hero(
                              tag: 'qt_brand_bird',
                              child: Container(
                                width: 62,
                                height: 62,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(20),
                                  gradient: QtColors.orbGradient,
                                  boxShadow: QtColors.floatShadow,
                                ),
                                alignment: Alignment.center,
                                child: const QtSvgIcon(
                                  QtIcon.birdPlane,
                                  size: 38,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            widget.fromProfile ? '登录同步你的行程' : '欢迎来到晴途',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 25,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.4,
                              color: QtColors.ink,
                            ),
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            '登录后云端保存分天行程与出行偏好，换机不丢失',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 13.5,
                              height: 1.5,
                              color: QtColors.inkSub,
                            ),
                          ),
                          if (widget.fromProfile && tripCount > 0) ...[
                            const SizedBox(height: 10),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: QtColors.blue50,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: QtColors.blue100),
                              ),
                              child: Row(
                                children: [
                                  const QtSvgIcon(
                                    QtIcon.sparkle,
                                    size: 15,
                                    color: QtColors.blue600,
                                  ),
                                  const SizedBox(width: 7),
                                  Expanded(
                                    child: Text(
                                      '绑定后将自动合并当前设备的 $tripCount 份行程',
                                      style: const TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w600,
                                        color: QtColors.blue700,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                          const SizedBox(height: 20),

                          // Phone + SMS Code Form Card
                          QtCard(
                            radius: 22,
                            padding: const EdgeInsets.all(18),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                _LoginInputShell(
                                  child: Row(
                                    children: [
                                      const Text(
                                        '+86',
                                        style: TextStyle(
                                          fontSize: 14.5,
                                          fontWeight: FontWeight.w700,
                                          color: QtColors.ink,
                                        ),
                                      ),
                                      Container(
                                        width: 1,
                                        height: 18,
                                        margin: const EdgeInsets.symmetric(horizontal: 10),
                                        color: QtColors.border,
                                      ),
                                      Expanded(
                                        child: TextField(
                                          controller: _phoneCtrl,
                                          enabled: !_submitting,
                                          keyboardType: TextInputType.phone,
                                          inputFormatters: [
                                            FilteringTextInputFormatter.digitsOnly,
                                            LengthLimitingTextInputFormatter(11),
                                          ],
                                          onChanged: (_) => setState(() => _errorText = null),
                                          decoration: const InputDecoration(
                                            hintText: '请输入 11 位手机号',
                                            border: InputBorder.none,
                                            isDense: true,
                                            contentPadding: EdgeInsets.zero,
                                          ),
                                          style: const TextStyle(
                                            fontSize: 15,
                                            color: QtColors.ink,
                                          ),
                                        ),
                                      ),
                                      if (_phoneCtrl.text.isNotEmpty)
                                        Semantics(
                                          button: true,
                                          label: '清空手机号',
                                          child: InkWell(
                                            onTap: () {
                                              _phoneCtrl.clear();
                                              setState(() => _errorText = null);
                                            },
                                            borderRadius: BorderRadius.circular(999),
                                            child: const Padding(
                                              padding: EdgeInsets.all(6),
                                              child: QtSvgIcon(
                                                QtIcon.close,
                                                size: 14,
                                                color: QtColors.inkTertiary,
                                              ),
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 12),
                                _LoginInputShell(
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: TextField(
                                          controller: _codeCtrl,
                                          enabled: !_submitting,
                                          keyboardType: TextInputType.number,
                                          inputFormatters: [
                                            FilteringTextInputFormatter.digitsOnly,
                                            LengthLimitingTextInputFormatter(6),
                                          ],
                                          onChanged: (_) => setState(() => _errorText = null),
                                          decoration: const InputDecoration(
                                            hintText: '请输入 6 位验证码',
                                            border: InputBorder.none,
                                            isDense: true,
                                            contentPadding: EdgeInsets.zero,
                                          ),
                                          style: const TextStyle(
                                            fontSize: 15,
                                            color: QtColors.ink,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Semantics(
                                        button: true,
                                        label: _countdownSeconds > 0
                                            ? '$_countdownSeconds秒后重发验证码'
                                            : '获取验证码',
                                        child: Material(
                                          color: (_countdownSeconds > 0 || !phoneReady)
                                              ? QtColors.surfaceSoft
                                              : QtColors.blue50,
                                          borderRadius: BorderRadius.circular(999),
                                          child: InkWell(
                                            onTap: (_countdownSeconds > 0 || _sendingCode)
                                                ? null
                                                : () => unawaited(_sendSmsCode()),
                                            borderRadius: BorderRadius.circular(999),
                                            child: Container(
                                              constraints: const BoxConstraints(
                                                minWidth: 92,
                                                minHeight: 34,
                                              ),
                                              padding: const EdgeInsets.symmetric(
                                                horizontal: 12,
                                                vertical: 7,
                                              ),
                                              alignment: Alignment.center,
                                              child: Text(
                                                _countdownSeconds > 0
                                                    ? '${_countdownSeconds}s 后重发'
                                                    : '获取验证码',
                                                style: TextStyle(
                                                  fontSize: 12.5,
                                                  fontWeight: FontWeight.w700,
                                                  color: (_countdownSeconds > 0 || !phoneReady)
                                                      ? QtColors.inkTertiary
                                                      : QtColors.blue600,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                if (_errorText != null) ...[
                                  const SizedBox(height: 8),
                                  Text(
                                    _errorText!,
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      color: QtColors.danger,
                                    ),
                                  ),
                                ],
                                const SizedBox(height: 16),
                                QtPrimaryCta(
                                  label: '登录 / 注册',
                                  height: 50,
                                  loading: _submitting,
                                  onPressed: () => unawaited(_submitPhoneLogin()),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 22),

                          // Quick OAuth Divider & Buttons
                          const Row(
                            children: [
                              Expanded(child: Divider(color: QtColors.border)),
                              Padding(
                                padding: EdgeInsets.symmetric(horizontal: 12),
                                child: Text(
                                  '其他方式快捷登录',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: QtColors.inkTertiary,
                                  ),
                                ),
                              ),
                              Expanded(child: Divider(color: QtColors.border)),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              _OAuthCircleButton(
                                icon: QtIcon.wechat,
                                label: '微信一键登录',
                                background: const Color(0xFFECFBF2),
                                borderColor: const Color(0xFFC7F2D9),
                                iconColor: const Color(0xFF07C160),
                                onTap: _handleUnavailableOAuth,
                              ),
                              const SizedBox(width: 36),
                              _OAuthCircleButton(
                                icon: QtIcon.apple,
                                label: 'Apple 登录',
                                background: const Color(0xFFF2F5F8),
                                borderColor: const Color(0xFFDCE5EE),
                                iconColor: QtColors.ink,
                                onTap: _handleUnavailableOAuth,
                              ),
                            ],
                          ),
                        ],
                      ),

                      // Bottom Legal Agreement Checkbox
                      Padding(
                        padding: const EdgeInsets.only(top: 24),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Semantics(
                              checked: _agreed,
                              button: true,
                              label: '我已阅读并同意用户协议与隐私政策',
                              child: InkWell(
                                onTap: () => setState(() => _agreed = !_agreed),
                                borderRadius: BorderRadius.circular(999),
                                child: SizedBox(
                                  width: 44,
                                  height: 44,
                                  child: Center(
                                    child: AnimatedContainer(
                                      duration: const Duration(milliseconds: 160),
                                      width: 20,
                                      height: 20,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: _agreed ? QtColors.blue500 : Colors.white,
                                        border: Border.all(
                                          color: _agreed
                                              ? QtColors.blue500
                                              : QtColors.blue300,
                                          width: 1.6,
                                        ),
                                      ),
                                      alignment: Alignment.center,
                                      child: _agreed
                                          ? const QtSvgIcon(
                                              QtIcon.check,
                                              size: 11,
                                              color: Colors.white,
                                            )
                                          : null,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.only(top: 11),
                                child: Text.rich(
                                  TextSpan(
                                    style: const TextStyle(
                                      fontSize: 12,
                                      height: 1.55,
                                      color: QtColors.inkSub,
                                    ),
                                    children: [
                                      const TextSpan(text: '我已阅读并同意 '),
                                      TextSpan(
                                        text: '《用户协议》',
                                        recognizer: _termsTap,
                                        style: const TextStyle(
                                          color: QtColors.blue600,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      const TextSpan(text: ' 与 '),
                                      TextSpan(
                                        text: '《隐私政策》',
                                        recognizer: _privacyTap,
                                        style: const TextStyle(
                                          color: QtColors.blue600,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      const TextSpan(
                                        text: '，未注册手机号验证后将自动创建晴途账号',
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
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

class _LoginInputShell extends StatelessWidget {
  const _LoginInputShell({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 50,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: QtColors.surfaceSoft,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: QtColors.border, width: 1.4),
      ),
      alignment: Alignment.center,
      child: child,
    );
  }
}

class _OAuthCircleButton extends StatelessWidget {
  const _OAuthCircleButton({
    required this.icon,
    required this.label,
    required this.background,
    required this.borderColor,
    required this.iconColor,
    required this.onTap,
  });

  final QtIcon icon;
  final String label;
  final Color background;
  final Color borderColor;
  final Color iconColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          child: Column(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: background,
                  border: Border.all(color: borderColor),
                ),
                alignment: Alignment.center,
                child: QtSvgIcon(icon, size: 22, color: iconColor),
              ),
              const SizedBox(height: 6),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 12,
                  color: QtColors.inkSub,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
