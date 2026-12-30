import 'dart:ui';

import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qingtu_app/core/theme/qt_colors.dart';
import 'package:qingtu_app/core/theme/qt_theme.dart';
import 'package:qingtu_app/core/widgets/qt_icons.dart';

/// Format 'YYYY-MM-DD' + daysCount into '5月16日 - 5月19日' or 'N 天行程'.
String formatDateRange(String? startDate, int daysCount) {
  if (startDate == null || startDate.isEmpty) return '$daysCount 天行程';
  final parsed = DateTime.tryParse(startDate);
  if (parsed == null) return '$daysCount 天行程';
  final end = parsed.add(Duration(days: daysCount > 1 ? daysCount - 1 : 0));
  return '${parsed.month}月${parsed.day}日 - ${end.month}月${end.day}日';
}

/// Format integer CNY amount with thousand separators (e.g. 8000 -> '8,000').
String formatYen(int amount) {
  final negative = amount < 0;
  final digits = amount.abs().toString();
  final buf = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    final posFromRight = digits.length - i;
    if (i > 0 && posFromRight % 3 == 0) buf.write(',');
    buf.write(digits[i]);
  }
  return negative ? '-$buf' : '$buf';
}

/// Budget tier label matching prototype app.js getBudgetTier().
String getBudgetTier(int budget) {
  if (budget <= 3500) return '轻巧经济';
  if (budget <= 8500) return '舒适品质';
  if (budget <= 14000) return '精致轻奢';
  return '奢享定制';
}

/// White-line bird brand mark inside glacier-blue rounded emblem.
class QtBirdLogo extends StatelessWidget {
  const QtBirdLogo({
    super.key,
    this.size = 56,
  });

  final double size;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '晴途飞鸟品牌图标',
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(size * 0.26),
          boxShadow: const [
            BoxShadow(
              color: Color(0x3838A3F1),
              blurRadius: 16,
              offset: Offset(0, 6),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(size * 0.26),
          child: SvgPicture.asset(
            'assets/logo/logo-bird.svg',
            width: size,
            height: size,
          ),
        ),
      ),
    );
  }
}

/// Circular gradient bird avatar (20–24px) matching prototype `.ai-bird-avatar` / `.brand-pill-icon`.
class QtBirdAvatar extends StatelessWidget {
  const QtBirdAvatar({
    super.key,
    this.size = 20,
  });

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: QtColors.orbGradient,
        boxShadow: [
          BoxShadow(
            color: Color(0x5538A3F1),
            blurRadius: 8,
            spreadRadius: -2,
            offset: Offset(0, 3),
          ),
        ],
      ),
      alignment: Alignment.center,
      child: QtSvgIcon(QtIcon.birdSm, size: size * 0.68, color: Colors.white),
    );
  }
}

/// Standard QingTu rounded white card with light glacier-blue border & soft shadow.
class QtCard extends StatelessWidget {
  const QtCard({
    required this.child,
    super.key,
    this.padding = const EdgeInsets.all(15),
    this.radius,
    this.gradient,
    this.borderColor,
    this.onTap,
    this.semanticLabel,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double? radius;
  final Gradient? gradient;
  final Color? borderColor;
  final VoidCallback? onTap;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final ext = Theme.of(context).extension<QtThemeExtension>()!;
    final r = radius ?? ext.cardRadius;
    final content = Container(
      decoration: BoxDecoration(
        color: gradient == null ? QtColors.surface : null,
        gradient: gradient,
        borderRadius: BorderRadius.circular(r),
        border: Border.all(color: borderColor ?? ext.border),
        boxShadow: ext.cardShadow,
      ),
      padding: padding,
      child: child,
    );

    if (onTap == null) return content;

    return Semantics(
      button: true,
      label: semanticLabel,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(r),
        child: content,
      ),
    );
  }
}

/// Unified custom top navigation bar matching prototype `.app-nav`.
class QtAppNav extends StatelessWidget {
  const QtAppNav({
    required this.title,
    super.key,
    this.leading,
    this.trailing,
  });

  final String title;
  final Widget? leading;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
        child: SizedBox(
          height: 38,
          child: Stack(
            alignment: Alignment.center,
            children: [
              if (leading != null)
                Align(alignment: Alignment.centerLeft, child: leading),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 76),
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.2,
                    color: QtColors.ink,
                  ),
                ),
              ),
              if (trailing != null)
                Align(alignment: Alignment.centerRight, child: trailing),
            ],
          ),
        ),
      ),
    );
  }
}

/// Circular white bordered icon button matching prototype `.nav-icon-btn` (36x36 visual, 44x44 tap target).
class QtNavIconButton extends StatelessWidget {
  const QtNavIconButton({
    required this.icon,
    required this.onTap,
    required this.semanticLabel,
    this.iconColor,
    super.key,
  });

  final QtIcon icon;
  final VoidCallback onTap;
  final String semanticLabel;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: semanticLabel,
      child: InkResponse(
        onTap: onTap,
        radius: 22,
        child: Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: iconColor != null ? QtColors.blue50 : QtColors.surface,
            border: Border.all(
              color: iconColor != null ? QtColors.blue200 : QtColors.border,
            ),
            boxShadow: const [
              BoxShadow(
                color: Color(0x0A152C42),
                blurRadius: 8,
                offset: Offset(0, 2),
              ),
            ],
          ),
          alignment: Alignment.center,
          child: QtSvgIcon(icon, size: 19, color: iconColor ?? QtColors.ink),
        ),
      ),
    );
  }
}

/// Glacier-blue soft pill text button matching prototype `.nav-text-btn`.
class QtNavTextButton extends StatelessWidget {
  const QtNavTextButton({
    required this.label,
    required this.onTap,
    super.key,
    this.fontSize = 13.5,
  });

  final String label;
  final VoidCallback onTap;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: Material(
        color: QtColors.blue50,
        borderRadius: BorderRadius.circular(999),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(999),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
            child: Text(
              label,
              style: TextStyle(
                fontSize: fontSize,
                fontWeight: FontWeight.w600,
                color: QtColors.blue600,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Full-pill glacier gradient primary CTA matching prototype `.primary-cta`.
class QtPrimaryCta extends StatelessWidget {
  const QtPrimaryCta({
    required this.label,
    required this.onPressed,
    super.key,
    this.icon,
    this.height = 50,
    this.fontSize = 15.5,
    this.loading = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final QtIcon? icon;
  final double height;
  final double fontSize;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !loading;
    return Semantics(
      button: true,
      label: label,
      child: Opacity(
        opacity: enabled ? 1.0 : 0.65,
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: QtColors.primaryGradient,
            borderRadius: BorderRadius.circular(999),
            boxShadow: QtColors.floatShadow,
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: enabled ? onPressed : null,
              borderRadius: BorderRadius.circular(999),
              child: SizedBox(
                height: height,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (loading)
                      const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    else ...[
                      if (icon != null) ...[
                        QtSvgIcon(icon!, size: 19, color: Colors.white),
                        const SizedBox(width: 7),
                      ],
                      Text(
                        label,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: fontSize,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.1,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Full-pill white bordered secondary CTA matching prototype `.secondary-cta`.
class QtSecondaryCta extends StatelessWidget {
  const QtSecondaryCta({
    required this.label,
    required this.onPressed,
    super.key,
    this.icon,
    this.height = 48,
    this.fontSize = 15,
  });

  final String label;
  final VoidCallback? onPressed;
  final QtIcon? icon;
  final double height;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: QtColors.surface,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: QtColors.blue200),
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onPressed,
            borderRadius: BorderRadius.circular(999),
            child: SizedBox(
              height: height,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (icon != null) ...[
                    QtSvgIcon(icon!, size: 19, color: QtColors.blue700),
                    const SizedBox(width: 7),
                  ],
                  Text(
                    label,
                    style: TextStyle(
                      color: QtColors.blue700,
                      fontSize: fontSize,
                      fontWeight: FontWeight.w600,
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

/// Frosted gradient bottom dock matching prototype `.bottom-dock`.
class QtBottomDock extends StatelessWidget {
  const QtBottomDock({
    required this.child,
    super.key,
    this.padding = const EdgeInsets.fromLTRB(20, 12, 20, 18),
    this.showTopBorder = false,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final bool showTopBorder;

  @override
  Widget build(BuildContext context) {
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Container(
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              stops: [0.0, 0.25, 1.0],
              colors: [
                Color(0x00F5FAFE),
                Color(0xF0F5FAFE),
                Color(0xFCF5FAFE),
              ],
            ),
            border: showTopBorder
                ? const Border(top: BorderSide(color: Color(0x1F38A3F1)))
                : null,
          ),
          child: SafeArea(
            top: false,
            child: Padding(padding: padding, child: child),
          ),
        ),
      ),
    );
  }
}

/// Pill-shaped text composer with inline voice + send buttons matching prototype `.composer-box`.
class QtPillComposer extends StatelessWidget {
  const QtPillComposer({
    required this.controller,
    required this.hintText,
    required this.onSubmit,
    super.key,
    this.onVoiceTap,
    this.sendIcon = QtIcon.send,
    this.sendSemanticLabel = '发送',
    this.sending = false,
  });

  final TextEditingController controller;
  final String hintText;
  final VoidCallback onSubmit;
  final VoidCallback? onVoiceTap;
  final QtIcon sendIcon;
  final String sendSemanticLabel;
  final bool sending;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 5, 6, 5),
      decoration: BoxDecoration(
        color: QtColors.surface,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: QtColors.blue200, width: 1.5),
        boxShadow: const [
          BoxShadow(
            color: Color(0x241F87D8),
            blurRadius: 14,
            spreadRadius: -6,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: controller,
              maxLength: 500,
              style: const TextStyle(fontSize: 14.5, color: QtColors.ink),
              decoration: InputDecoration(
                hintText: hintText,
                hintStyle: const TextStyle(fontSize: 14, color: QtColors.inkTertiary),
                counterText: '',
                isDense: true,
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(vertical: 8),
              ),
              onSubmitted: (_) => onSubmit(),
            ),
          ),
          if (onVoiceTap != null) ...[
            const SizedBox(width: 6),
            Semantics(
              button: true,
              label: '切换语音输入',
              child: Material(
                color: QtColors.blue50,
                shape: const CircleBorder(),
                child: InkWell(
                  onTap: onVoiceTap,
                  customBorder: const CircleBorder(),
                  child: const SizedBox(
                    width: 36,
                    height: 36,
                    child: Center(
                      child: QtSvgIcon(QtIcon.mic, size: 19, color: QtColors.blue600),
                    ),
                  ),
                ),
              ),
            ),
          ],
          const SizedBox(width: 6),
          Semantics(
            button: true,
            label: sendSemanticLabel,
            child: DecoratedBox(
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: QtColors.primaryGradient,
              ),
              child: Material(
                color: Colors.transparent,
                shape: const CircleBorder(),
                child: InkWell(
                  onTap: sending ? null : onSubmit,
                  customBorder: const CircleBorder(),
                  child: SizedBox(
                    width: 36,
                    height: 36,
                    child: Center(
                      child: sending
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : QtSvgIcon(sendIcon, size: 17, color: Colors.white),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Frosted glass overlay badge matching prototype `.glass-pill`.
class QtGlassPill extends StatelessWidget {
  const QtGlassPill({
    required this.label,
    super.key,
    this.icon,
  });

  final String label;
  final QtIcon? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xE0FFFFFF),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            QtSvgIcon(icon!, size: 14, color: QtColors.blue700),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: QtColors.blue700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Soft metadata pill matching prototype `.meta-pill` / `.meta-pill.accent`.
class QtMetaPill extends StatelessWidget {
  const QtMetaPill({
    required this.label,
    super.key,
    this.icon,
    this.accent = false,
  });

  final String label;
  final QtIcon? icon;
  final bool accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: accent ? QtColors.blue50 : QtColors.surfaceSoft,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: accent ? QtColors.blue100 : QtColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            QtSvgIcon(
              icon!,
              size: 13.5,
              color: accent ? QtColors.blue700 : QtColors.inkSub,
            ),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: accent ? QtColors.blue700 : QtColors.inkSub,
            ),
          ),
        ],
      ),
    );
  }
}

/// Selectable glacier pill chip matching prototype `.chip` / `.chip.selected`.
class QtChip extends StatelessWidget {
  const QtChip({
    required this.label,
    required this.selected,
    required this.onTap,
    super.key,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: Material(
        color: selected ? QtColors.blue100 : QtColors.surfaceSoft,
        borderRadius: BorderRadius.circular(999),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(999),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: selected ? QtColors.blue400 : QtColors.border,
              ),
            ),
            child: Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                color: selected ? QtColors.blue700 : QtColors.inkSub,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Semantic category badge matching prototype `.cat-badge` (radius 7px).
class QtCategoryTag extends StatelessWidget {
  const QtCategoryTag({
    required this.category,
    super.key,
  });

  final String category;

  @override
  Widget build(BuildContext context) {
    final (label, fg, bg) = switch (category) {
      'sight' => ('景点', QtColors.sightFg, QtColors.sightBg),
      'food' => ('美食', QtColors.foodFg, QtColors.foodBg),
      'transit' => ('交通', QtColors.transitFg, QtColors.transitBg),
      'stay' => ('住宿', QtColors.stayFg, QtColors.stayBg),
      _ => ('活动', QtColors.blue600, QtColors.blue100),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2.5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(7),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
          color: fg,
        ),
      ),
    );
  }
}

/// Shows a prototype-styled rounded-28px bottom sheet with drag handle and close button.
Future<T?> showQtBottomSheet<T>({
  required BuildContext context,
  required String title,
  required WidgetBuilder builder,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: const Color(0x47102840),
    builder: (sheetCtx) {
      final viewInsets = MediaQuery.of(sheetCtx).viewInsets;
      return Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(sheetCtx).size.height * 0.82,
        ),
        padding: EdgeInsets.only(bottom: viewInsets.bottom),
        decoration: const BoxDecoration(
          color: QtColors.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          boxShadow: [
            BoxShadow(
              color: Color(0x290F2A44),
              blurRadius: 40,
              offset: Offset(0, -14),
            ),
          ],
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 26),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 38,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 14),
                    decoration: BoxDecoration(
                      color: QtColors.border,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: QtColors.ink,
                        ),
                      ),
                    ),
                    Semantics(
                      button: true,
                      label: '关闭弹窗',
                      child: Material(
                        color: QtColors.surfaceSoft,
                        shape: const CircleBorder(),
                        child: InkWell(
                          onTap: () => Navigator.of(sheetCtx).pop(),
                          customBorder: const CircleBorder(),
                          child: const SizedBox(
                            width: 30,
                            height: 30,
                            child: Center(
                              child: QtSvgIcon(QtIcon.close, size: 15, color: QtColors.inkSub),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                builder(sheetCtx),
              ],
            ),
          ),
        ),
      );
    },
  );
}
