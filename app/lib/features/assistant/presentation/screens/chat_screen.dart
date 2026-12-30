import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qingtu_app/core/theme/qt_colors.dart';
import 'package:qingtu_app/core/widgets/qt_common_widgets.dart';
import 'package:qingtu_app/core/widgets/qt_icons.dart';
import 'package:qingtu_app/features/assistant/domain/intent_models.dart';
import 'package:qingtu_app/features/assistant/presentation/providers/assistant_providers.dart';

/// Page 03: AI Text Chat Customization Screen (/assistant/chat) — 1:1 aligned with prototype.
class ChatScreen extends ConsumerStatefulWidget {
  const ChatScreen({super.key});

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  final _controller = TextEditingController();
  final _scrollController = ScrollController();
  bool _sending = false;

  static const _quickPresets = <(String, String)>[
    ('预算改到 ¥6,000', '帮我把预算调整到 6000，节奏更轻松一点'),
    ('大理 3 天松弛游', '我想去大理玩 3 天，和好友结伴，预算 4000，喜欢拍照和咖啡'),
    ('泉州 3 天美食', '周末独自去泉州玩 3 天，预算 3000，想吃古早味逛古寺'),
    ('不想早起', '不想早起，每天 10 点以后再出发'),
  ];

  @override
  void initState() {
    super.initState();
    final seeded = ref.read(draftIntentProvider).rawInput;
    if (seeded != null && seeded.isNotEmpty) {
      _controller.text = seeded;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _submit(String text) async {
    if (_sending || text.trim().isEmpty) return;
    setState(() => _sending = true);
    _controller.clear();
    await ref.read(chatControllerProvider.notifier).sendMessage(text);
    if (!mounted) return;
    setState(() => _sending = false);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 240),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final chatState = ref.watch(chatControllerProvider);

    return Scaffold(
      body: Stack(
        children: [
          Column(
            children: [
              QtAppNav(
                title: 'AI 文字定制',
                leading: QtNavIconButton(
                  icon: QtIcon.back,
                  semanticLabel: '返回',
                  onTap: () {
                    if (context.canPop()) {
                      context.pop();
                    } else {
                      context.go('/');
                    }
                  },
                ),
                trailing: QtNavTextButton(
                  label: '切到语音',
                  onTap: () => context.pushReplacement('/assistant/voice'),
                ),
              ),
              Expanded(
                child: switch (chatState) {
                  AsyncData(:final value) => ListView.builder(
                      controller: _scrollController,
                      padding: const EdgeInsets.fromLTRB(18, 6, 18, 136),
                      itemCount: value.length,
                      itemBuilder: (context, index) => _ChatTurnBubble(turn: value[index]),
                    ),
                  AsyncLoading() => const Center(child: CircularProgressIndicator()),
                  AsyncError(:final error) => Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text('$error', textAlign: TextAlign.center),
                            const SizedBox(height: 12),
                            SizedBox(
                              width: 150,
                              child: QtPrimaryCta(
                                label: '重新对话',
                                height: 42,
                                fontSize: 13.5,
                                onPressed: () => ref.invalidate(chatControllerProvider),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                },
              ),
            ],
          ),
          // Frosted bottom composer dock
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: QtBottomDock(
              showTopBorder: true,
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    height: 32,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: _quickPresets.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 6),
                      itemBuilder: (context, i) {
                        final (label, text) = _quickPresets[i];
                        return Material(
                          color: QtColors.surface,
                          borderRadius: BorderRadius.circular(999),
                          child: InkWell(
                            onTap: () => _submit(text),
                            borderRadius: BorderRadius.circular(999),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10),
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(color: QtColors.blue100),
                              ),
                              child: Text(
                                label,
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  color: QtColors.blue700,
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 8),
                  QtPillComposer(
                    controller: _controller,
                    hintText: '例如：去京都 4 天，预算 8000，不想早起…',
                    sending: _sending,
                    sendSemanticLabel: '发送消息',
                    onVoiceTap: () => context.pushReplacement('/assistant/voice'),
                    onSubmit: () => _submit(_controller.text),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ChatTurnBubble extends StatelessWidget {
  const _ChatTurnBubble({required this.turn});

  final ChatTurn turn;

  @override
  Widget build(BuildContext context) {
    final isUser = turn.role == 'user';
    final intent = turn.parsedIntent;

    return Padding(
      padding: const EdgeInsets.only(bottom: 13),
      child: Align(
        alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: MediaQuery.of(context).size.width * 0.88,
          ),
          child: Column(
            crossAxisAlignment: isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
            children: [
              if (!isUser)
                const Padding(
                  padding: EdgeInsets.only(left: 2, bottom: 6),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      QtBirdAvatar(size: 22),
                      SizedBox(width: 6),
                      Text(
                        '晴羽 AI',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: QtColors.blue600,
                        ),
                      ),
                    ],
                  ),
                ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: isUser ? null : QtColors.surface,
                  gradient: isUser ? QtColors.primaryGradient : null,
                  border: isUser ? null : Border.all(color: QtColors.border),
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(isUser ? 18 : 6),
                    topRight: Radius.circular(isUser ? 6 : 18),
                    bottomLeft: const Radius.circular(18),
                    bottomRight: const Radius.circular(18),
                  ),
                  boxShadow: isUser
                      ? const [
                          BoxShadow(
                            color: Color(0x7038A3F1),
                            blurRadius: 18,
                            spreadRadius: -8,
                            offset: Offset(0, 8),
                          ),
                        ]
                      : const [
                          BoxShadow(
                            color: Color(0x171F87D8),
                            blurRadius: 14,
                            spreadRadius: -6,
                            offset: Offset(0, 4),
                          ),
                        ],
                ),
                child: Text(
                  turn.content,
                  style: TextStyle(
                    color: isUser ? Colors.white : QtColors.ink,
                    fontSize: 14.5,
                    height: 1.55,
                  ),
                ),
              ),
              if (intent != null && intent.canSubmit) ...[
                const SizedBox(height: 8),
                _ParsedIntentSummaryCard(intent: intent),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _ParsedIntentSummaryCard extends StatelessWidget {
  const _ParsedIntentSummaryCard({required this.intent});

  final TravelIntent intent;

  @override
  Widget build(BuildContext context) {
    final daysStr = '${intent.daysCount ?? 3} 天 · ${intent.rhythm ?? '松弛慢游'}';
    final budgetStr = intent.budget != null ? '约 ¥${formatYen(intent.budget!)}' : '待确认';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 13, 14, 14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFFFFFF), Color(0xFFF0F8FF)],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: QtColors.blue200),
        boxShadow: const [
          BoxShadow(
            color: Color(0x2E1F87D8),
            blurRadius: 20,
            spreadRadius: -10,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  QtSvgIcon(QtIcon.sparkle, size: 14, color: QtColors.blue700),
                  SizedBox(width: 6),
                  Text(
                    'AI 已识别需求',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: QtColors.blue700,
                    ),
                  ),
                ],
              ),
              Text(
                '可继续补充或确认',
                style: TextStyle(fontSize: 11, color: QtColors.inkTertiary),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(child: _IntentGridCell(label: '目的地', value: intent.destination ?? '待填')),
              const SizedBox(width: 7),
              Expanded(child: _IntentGridCell(label: '行程天数', value: daysStr)),
            ],
          ),
          const SizedBox(height: 7),
          Row(
            children: [
              Expanded(child: _IntentGridCell(label: '同行人', value: intent.companions ?? '情侣双人')),
              const SizedBox(width: 7),
              Expanded(child: _IntentGridCell(label: '参考预算', value: budgetStr)),
            ],
          ),
          const SizedBox(height: 11),
          QtPrimaryCta(
            label: '核对偏好并生成行程 →',
            height: 40,
            fontSize: 13,
            onPressed: () => unawaited(context.push('/assistant/confirm')),
          ),
        ],
      ),
    );
  }
}

class _IntentGridCell extends StatelessWidget {
  const _IntentGridCell({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: const Color(0xE6FFFFFF),
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: QtColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 10.5, color: QtColors.inkTertiary),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: QtColors.ink,
            ),
          ),
        ],
      ),
    );
  }
}
