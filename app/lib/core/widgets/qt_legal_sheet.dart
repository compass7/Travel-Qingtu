import 'package:material_ui/material_ui.dart';
import 'package:qingtu_app/core/theme/qt_colors.dart';
import 'package:qingtu_app/core/widgets/qt_common_widgets.dart';

enum QtLegalDocKind { terms, privacy }

/// Reusable bottom sheet presenting QingTu's User Agreement or Privacy Policy.
Future<void> showQtLegalSheet(
  BuildContext context, {
  required QtLegalDocKind kind,
}) {
  final isTerms = kind == QtLegalDocKind.terms;
  final title = isTerms ? '晴途用户协议' : '晴途隐私政策';
  final sections = isTerms
      ? const <(String, String)>[
          (
            '1. 服务范围',
            '晴途 QingTu 专注于 AI 旅行计划定制，支持语音或文字描述需求并生成可微调的分天行程与预算建议。',
          ),
          (
            '2. 参考信息说明',
            '行程中的景点开放时间、门票参考价及交通耗时由 AI 结合公开地理数据整理，仅供参考，出行前请以官方实时信息为准。',
          ),
          (
            '3. 合理使用与额度',
            '为保障稳定体验，每日免费提供行程生成 5 次、AI 局部微调 30 次及实时语音 30 次额度，请勿进行自动化刷量。',
          ),
        ]
      : const <(String, String)>[
          (
            '1. 语音隐私零落盘',
            '录音仅用于实时语音识别，音频流在内存中转发至语音服务并即时丢弃，绝不落盘或留存录音文件。',
          ),
          (
            '2. 数据最小化原则',
            '我们仅保存你的分天行程、出行偏好及必要的登录会话凭据，用于跨设备同步与个性化行程推荐。',
          ),
          (
            '3. 注销与彻底清除',
            '你可随时前往「我的 → 注销账号并清除数据」一键发起账号注销，系统将级联永久清除所有云端个人数据。',
          ),
        ];

  return showQtBottomSheet<void>(
    context: context,
    title: title,
    builder: (sheetCtx) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final (heading, body) in sections) ...[
            Text(
              heading,
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: QtColors.ink,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              body,
              style: const TextStyle(
                fontSize: 13,
                height: 1.6,
                color: QtColors.inkSub,
              ),
            ),
            const SizedBox(height: 12),
          ],
          const SizedBox(height: 4),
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
