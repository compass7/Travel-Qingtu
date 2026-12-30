import 'package:material_ui/material_ui.dart';
import 'package:qingtu_app/core/theme/qt_colors.dart';
import 'package:qingtu_app/core/widgets/qt_common_widgets.dart';
import 'package:qingtu_app/core/widgets/qt_icons.dart';
import 'package:qingtu_app/features/profile/domain/profile_models.dart';

/// Bottom sheet to edit traveler nickname and avatar gradient preset.
Future<(String, String)?> showEditProfileSheet(
  BuildContext context, {
  required String currentNickname,
  required String currentAvatarPreset,
}) {
  final ctrl = TextEditingController(text: currentNickname);
  var selectedPreset = currentAvatarPreset;

  return showQtBottomSheet<(String, String)>(
    context: context,
    title: '编辑个人资料',
    builder: (sheetCtx) {
      return StatefulBuilder(
        builder: (context, setModalState) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                '选择头像主题',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: QtColors.inkSub,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final preset in kAvatarPresets)
                    Semantics(
                      button: true,
                      selected: selectedPreset == preset.id,
                      label: '头像主题 ${preset.label}',
                      child: InkWell(
                        onTap: () => setModalState(() => selectedPreset = preset.id),
                        borderRadius: BorderRadius.circular(16),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 46,
                              height: 46,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(15),
                                gradient: LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [Color(preset.startHex), Color(preset.endHex)],
                                ),
                                border: selectedPreset == preset.id
                                    ? Border.all(color: QtColors.ink, width: 2.2)
                                    : null,
                              ),
                              alignment: Alignment.center,
                              child: const QtSvgIcon(
                                QtIcon.birdPlane,
                                size: 26,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              preset.label,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: selectedPreset == preset.id
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: selectedPreset == preset.id
                                    ? QtColors.ink
                                    : QtColors.inkTertiary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              const Text(
                '旅行昵称',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: QtColors.inkSub,
                ),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: ctrl,
                maxLength: 16,
                decoration: InputDecoration(
                  hintText: '输入你的昵称',
                  counterText: '',
                  filled: true,
                  fillColor: QtColors.surfaceSoft,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: QtColors.border),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: QtColors.border),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              QtPrimaryCta(
                label: '保存资料',
                height: 48,
                fontSize: 14.5,
                onPressed: () {
                  final nextNick = ctrl.text.trim();
                  if (nextNick.isEmpty) return;
                  Navigator.of(sheetCtx).pop((nextNick, selectedPreset));
                },
              ),
            ],
          );
        },
      );
    },
  ).whenComplete(ctrl.dispose);
}

/// Bottom sheet to add a custom travel habit chip.
Future<String?> showAddHabitSheet(BuildContext context) {
  final ctrl = TextEditingController();
  return showQtBottomSheet<String>(
    context: context,
    title: '添加自定义出行习惯',
    builder: (sheetCtx) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            '例如：不吃辣、带宠物同行、偏爱人文博物馆',
            style: TextStyle(fontSize: 12.5, color: QtColors.inkSub),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: ctrl,
            maxLength: 14,
            autofocus: true,
            decoration: InputDecoration(
              hintText: '输入习惯标签（最多 14 字）',
              filled: true,
              fillColor: QtColors.surfaceSoft,
              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: QtColors.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: QtColors.border),
              ),
            ),
          ),
          const SizedBox(height: 12),
          QtPrimaryCta(
            label: '添加并启用',
            height: 46,
            fontSize: 14,
            onPressed: () {
              final text = ctrl.text.trim();
              if (text.isEmpty) return;
              Navigator.of(sheetCtx).pop(text);
            },
          ),
        ],
      );
    },
  ).whenComplete(ctrl.dispose);
}

/// Generic compact single-choice picker sheet for home city or budget tier.
Future<String?> showOptionPickerSheet(
  BuildContext context, {
  required String title,
  required List<String> options,
  required String selected,
}) {
  return showQtBottomSheet<String>(
    context: context,
    title: title,
    builder: (sheetCtx) {
      return Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final item in options)
            QtChip(
              label: item,
              selected: item == selected,
              onTap: () => Navigator.of(sheetCtx).pop(item),
            ),
        ],
      );
    },
  );
}

/// Visual daily AI quota progress breakdown sheet powered by real /v1/me/quota data.
Future<void> showQuotaDetailSheet(
  BuildContext context, {
  DailyQuotaSummary summary = kDefaultQuotaSummary,
}) {
  final displayItems = summary.items.isEmpty ? kDefaultQuotaSummary.items : summary.items;

  return showQtBottomSheet<void>(
    context: context,
    title: '每日 AI 免费额度',
    builder: (sheetCtx) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final item in displayItems) ...[
            Row(
              children: [
                Expanded(
                  child: Text(
                    item.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: QtColors.ink,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    '剩余 ${item.remaining} / ${item.limit} 次/日',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.end,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: QtColors.blue600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: item.limit > 0 ? (item.remaining / item.limit).clamp(0.0, 1.0) : 0,
                minHeight: 7,
                backgroundColor: QtColors.blue50,
                valueColor: const AlwaysStoppedAnimation<Color>(QtColors.blue500),
              ),
            ),
            const SizedBox(height: 14),
          ],
          const Text(
            '所有免费额度将于每日 00:00（北京时间）自动重置。',
            style: TextStyle(fontSize: 12, color: QtColors.inkTertiary),
          ),
          const SizedBox(height: 14),
          QtPrimaryCta(
            label: '我知道了',
            height: 46,
            fontSize: 14,
            onPressed: () => Navigator.of(sheetCtx).pop(),
          ),
        ],
      );
    },
  );
}

/// About QingTu brand info sheet.
Future<void> showAboutQingTuSheet(BuildContext context) {
  return showQtBottomSheet<void>(
    context: context,
    title: '关于晴途 QingTu',
    builder: (sheetCtx) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(17),
                  gradient: QtColors.orbGradient,
                ),
                alignment: Alignment.center,
                child: const QtSvgIcon(QtIcon.birdPlane, size: 32, color: Colors.white),
              ),
              const SizedBox(width: 14),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '晴途 QingTu',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: QtColors.ink,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      '版本 v0.1.0 · 说一句话，自由出发',
                      style: TextStyle(fontSize: 12.5, color: QtColors.inkSub),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Text(
            '晴途专注于「定制旅行计划」这一件事。通过语音或文字一句话，AI 为你梳理顺路、可微调、带预算的分天行程。',
            style: TextStyle(fontSize: 13, height: 1.6, color: QtColors.inkSub),
          ),
          const SizedBox(height: 16),
          QtPrimaryCta(
            label: '关闭',
            height: 46,
            fontSize: 14,
            onPressed: () => Navigator.of(sheetCtx).pop(),
          ),
        ],
      );
    },
  );
}

/// Two-step destructive account deletion confirmation sheet (maps to DELETE /v1/me).
Future<bool> showDeleteAccountSheet(BuildContext context) async {
  final confirmed = await showQtBottomSheet<bool>(
    context: context,
    title: '注销账号并清除数据',
    builder: (sheetCtx) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(
              color: QtColors.dangerBg,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Text(
              '注销后将永久删除你的晴途账号、所有已保存的分天行程以及常驻出行偏好，数据不可恢复。',
              style: TextStyle(
                fontSize: 13,
                height: 1.55,
                color: QtColors.danger,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: QtSecondaryCta(
                  label: '再想想',
                  height: 46,
                  fontSize: 14,
                  onPressed: () => Navigator.of(sheetCtx).pop(false),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Semantics(
                  button: true,
                  label: '确认注销账号并清除数据',
                  child: Material(
                    color: QtColors.danger,
                    borderRadius: BorderRadius.circular(999),
                    child: InkWell(
                      onTap: () => Navigator.of(sheetCtx).pop(true),
                      borderRadius: BorderRadius.circular(999),
                      child: const SizedBox(
                        height: 46,
                        child: Center(
                          child: Text(
                            '确认注销',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      );
    },
  );
  return confirmed ?? false;
}
