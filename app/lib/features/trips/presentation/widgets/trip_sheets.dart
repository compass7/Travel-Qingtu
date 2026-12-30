import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qingtu_app/core/theme/qt_colors.dart';
import 'package:qingtu_app/core/widgets/qt_common_widgets.dart';
import 'package:qingtu_app/core/widgets/qt_icons.dart';
import 'package:qingtu_app/features/trips/domain/trip_models.dart';

/// Shared helper to format duration_min into concise Chinese text.
String formatDurationMin(int? durationMin) {
  if (durationMin == null || durationMin <= 0) return '约 1.5 小时';
  if (durationMin < 60) return '约 $durationMin 分钟';
  final hours = durationMin / 60;
  final formatted = hours == hours.roundToDouble()
      ? hours.round().toString()
      : hours.toStringAsFixed(1);
  return '约 $formatted 小时';
}

/// Generates a clean local export text fallback when needed.
String buildFallbackExportText(TripDetailModel trip) {
  final buf = StringBuffer()
    ..writeln('【晴途 AI 定制行程】${trip.destination}（${trip.daysCount}天 · ${trip.rhythm}）')
    ..writeln(
      '日期：${formatDateRange(trip.startDate, trip.daysCount)} | 参考预算：¥${formatYen(trip.budget)}',
    )
    ..writeln();
  for (final day in trip.days) {
    buf.writeln('Day ${day.dayNum} · ${day.title}');
    for (final node in day.nodes) {
      final costStr = node.cost > 0 ? ' · 约¥${formatYen(node.cost)}' : '';
      buf.writeln(
        '  ${node.startTime}  ${node.title}（${formatDurationMin(node.durationMin)}$costStr）',
      );
    }
  }
  return buf.toString().trimRight();
}

/// Bottom Sheet 1: Export / Share itinerary plain text preview + one-tap copy.
Future<void> showShareTripSheet({
  required BuildContext context,
  required String exportText,
  required VoidCallback onCopy,
}) {
  return showQtBottomSheet<void>(
    context: context,
    title: '导出行程文本',
    builder: (sheetCtx) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            constraints: const BoxConstraints(minHeight: 170, maxHeight: 260),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: QtColors.blue50,
              borderRadius: BorderRadius.circular(14),
            ),
            child: SingleChildScrollView(
              child: SelectableText(
                exportText,
                style: const TextStyle(
                  fontSize: 12,
                  height: 1.55,
                  color: QtColors.ink,
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          QtPrimaryCta(
            label: '一键复制完整行程',
            height: 44,
            fontSize: 14,
            onPressed: () {
              onCopy();
              Navigator.of(sheetCtx).pop();
            },
          ),
        ],
      );
    },
  );
}

/// Bottom Sheet 1B: Social Share Sheet (WeChat, Moments, Xiaohongshu, Save Poster).
Future<void> showSocialShareSheet({
  required BuildContext context,
  required TripDetailModel trip,
  required void Function(String message) onNotify,
}) {
  final total = trip.computedTotalCost;
  final stopCount = trip.days.fold<int>(0, (sum, d) => sum + d.nodes.length);

  void handleChannel(BuildContext sheetCtx, String channel) {
    Navigator.of(sheetCtx).pop();
    switch (channel) {
      case 'wechat':
        final cardText = '【晴途 AI 行程卡片】${trip.destination} ${trip.daysCount}日${trip.rhythm}\n'
            '${trip.tagline ?? ''}\n'
            '共 $stopCount 站 · 预估 ¥${formatYen(total)}';
        unawaited(Clipboard.setData(ClipboardData(text: cardText)));
        onNotify('已生成「${trip.destination}」微信卡片文案，可发给同行好友');
      case 'moments':
        onNotify('已生成朋友圈精简海报，前往微信一键发布');
      case 'xiaohongshu':
        final xhsNote = '✨ ${trip.destination} ${trip.daysCount}天${trip.rhythm}攻略（预估 ¥${formatYen(total)}）\n'
            '${trip.tagline ?? ''}\n'
            '${trip.days.map((d) => 'Day ${d.dayNum}：${d.title}').join('\n')}\n'
            '#晴途AI旅行 #旅行攻略 #说走就走';
        unawaited(Clipboard.setData(ClipboardData(text: xhsNote)));
        onNotify('已生成小红书攻略图文并复制笔记文案');
      case 'poster':
        onNotify('高清行程长图已准备就绪');
    }
  }

  return showQtBottomSheet<void>(
    context: context,
    title: '分享专属行程',
    builder: (sheetCtx) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          // Glacier-blue itinerary poster preview card
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 14),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                stops: [0.0, 0.56, 1.0],
                colors: [Color(0xFFE6F4FF), Color(0xFFF4FAFF), Color(0xFFFFFFFF)],
              ),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: QtColors.blue200),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x3D1F87D8),
                  blurRadius: 22,
                  spreadRadius: -12,
                  offset: Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        QtSvgIcon(QtIcon.birdSm, size: 15, color: QtColors.blue700),
                        SizedBox(width: 5),
                        Text(
                          '晴途 AI 定制攻略',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: QtColors.blue700,
                          ),
                        ),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                      decoration: BoxDecoration(
                        color: const Color(0xE0FFFFFF),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: QtColors.blue100),
                      ),
                      child: Text(
                        formatDateRange(trip.startDate, trip.daysCount),
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: QtColors.blue600,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  '${trip.destination} · ${trip.daysCount}日${trip.rhythm}',
                  style: const TextStyle(
                    fontSize: 17.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.3,
                    color: QtColors.ink,
                  ),
                ),
                if (trip.tagline != null && trip.tagline!.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    trip.tagline!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12.5,
                      height: 1.45,
                      color: QtColors.inkSub,
                    ),
                  ),
                ],
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    QtMetaPill(label: '${trip.daysCount} 天 $stopCount 站', accent: true),
                    QtMetaPill(label: trip.companions),
                    QtMetaPill(label: '预估 ¥${formatYen(total)}'),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          const Text(
            '选择分享平台',
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: QtColors.inkSub,
            ),
          ),
          const SizedBox(height: 10),

          Row(
            children: [
              Expanded(
                child: _ShareChannelTile(
                  name: '微信好友',
                  tag: '行程卡片',
                  bgColor: const Color(0xFFE9F9F0),
                  borderColor: const Color(0xFFC3EED5),
                  iconWidget: const QtSvgIcon(
                    QtIcon.wechat,
                    size: 25,
                    color: Color(0xFF07C160),
                  ),
                  onTap: () => handleChannel(sheetCtx, 'wechat'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _ShareChannelTile(
                  name: '朋友圈',
                  tag: '精美海报',
                  bgColor: const Color(0xFFEDF9F1),
                  borderColor: const Color(0xFFC8EED6),
                  iconWidget: const QtSvgIcon(
                    QtIcon.moments,
                    size: 24,
                    color: Color(0xFF1DA855),
                  ),
                  onTap: () => handleChannel(sheetCtx, 'moments'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _ShareChannelTile(
                  name: '小红书',
                  tag: '攻略笔记',
                  bgColor: const Color(0xFFFFF0F2),
                  borderColor: const Color(0xFFFFD1D8),
                  iconWidget: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFF2442),
                      borderRadius: BorderRadius.circular(7),
                    ),
                    child: const Text(
                      '小红书',
                      style: TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                        height: 1,
                      ),
                    ),
                  ),
                  onTap: () => handleChannel(sheetCtx, 'xiaohongshu'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _ShareChannelTile(
                  name: '保存长图',
                  tag: '高清原图',
                  bgColor: QtColors.blue50,
                  borderColor: QtColors.blue200,
                  iconWidget: const QtSvgIcon(
                    QtIcon.poster,
                    size: 23,
                    color: QtColors.blue600,
                  ),
                  onTap: () => handleChannel(sheetCtx, 'poster'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9.5),
            decoration: BoxDecoration(
              color: QtColors.blue50,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: QtColors.blue100),
            ),
            child: const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: EdgeInsets.only(top: 1.5),
                  child: QtSvgIcon(QtIcon.sparkle, size: 14.5, color: QtColors.blue700),
                ),
                SizedBox(width: 7),
                Expanded(
                  child: Text(
                    '分享到小红书时，将自动生成带时间轴与预算拆解的种草笔记文案及话题标签，一键发布更省心。',
                    style: TextStyle(
                      fontSize: 12,
                      height: 1.48,
                      color: QtColors.blue700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      );
    },
  );
}

class _ShareChannelTile extends StatelessWidget {
  const _ShareChannelTile({
    required this.name,
    required this.tag,
    required this.bgColor,
    required this.borderColor,
    required this.iconWidget,
    required this.onTap,
  });

  final String name;
  final String tag;
  final Color bgColor;
  final Color borderColor;
  final Widget iconWidget;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '分享到$name',
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: bgColor,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: borderColor),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x2E152C42),
                      blurRadius: 16,
                      spreadRadius: -8,
                      offset: Offset(0, 6),
                    ),
                  ],
                ),
                alignment: Alignment.center,
                child: iconWidget,
              ),
              const SizedBox(height: 7),
              Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: QtColors.ink,
                ),
              ),
              const SizedBox(height: 1),
              Text(
                tag,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 10.5,
                  color: QtColors.inkTertiary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Bottom Sheet 2: Node Edit Sheet (reorder, swap alternatives, edit time/cost/note, delete).
Future<void> showNodeEditSheet({
  required BuildContext context,
  required TripNodeModel node,
  required int nodeIndex,
  required int totalNodes,
  required VoidCallback onMoveUp,
  required VoidCallback onMoveDown,
  required void Function(int altIndex) onSwapAlt,
  required void Function({
    required String startTime,
    required int cost,
    required String note,
  }) onSave,
  required VoidCallback? onDelete,
}) {
  return showQtBottomSheet<void>(
    context: context,
    title: '微调行程节点',
    builder: (sheetCtx) => _NodeEditSheetBody(
      node: node,
      canMoveUp: nodeIndex > 0,
      canMoveDown: nodeIndex < totalNodes - 1,
      onMoveUp: () {
        Navigator.of(sheetCtx).pop();
        onMoveUp();
      },
      onMoveDown: () {
        Navigator.of(sheetCtx).pop();
        onMoveDown();
      },
      onSwapAlt: (altIndex) {
        Navigator.of(sheetCtx).pop();
        onSwapAlt(altIndex);
      },
      onSave: ({required startTime, required cost, required note}) {
        Navigator.of(sheetCtx).pop();
        onSave(startTime: startTime, cost: cost, note: note);
      },
      onDelete: onDelete == null
          ? null
          : () {
              Navigator.of(sheetCtx).pop();
              onDelete();
            },
    ),
  );
}

class _NodeEditSheetBody extends StatefulWidget {
  const _NodeEditSheetBody({
    required this.node,
    required this.canMoveUp,
    required this.canMoveDown,
    required this.onMoveUp,
    required this.onMoveDown,
    required this.onSwapAlt,
    required this.onSave,
    this.onDelete,
  });

  final TripNodeModel node;
  final bool canMoveUp;
  final bool canMoveDown;
  final VoidCallback onMoveUp;
  final VoidCallback onMoveDown;
  final void Function(int altIndex) onSwapAlt;
  final void Function({
    required String startTime,
    required int cost,
    required String note,
  }) onSave;
  final VoidCallback? onDelete;

  @override
  State<_NodeEditSheetBody> createState() => _NodeEditSheetBodyState();
}

class _NodeEditSheetBodyState extends State<_NodeEditSheetBody> {
  late final TextEditingController _timeCtrl;
  late final TextEditingController _costCtrl;
  late final TextEditingController _noteCtrl;

  @override
  void initState() {
    super.initState();
    _timeCtrl = TextEditingController(text: widget.node.startTime);
    _costCtrl = TextEditingController(text: '${widget.node.cost}');
    _noteCtrl = TextEditingController(text: widget.node.note ?? '');
  }

  @override
  void dispose() {
    _timeCtrl.dispose();
    _costCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final alts = widget.node.alternatives;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        // Reorder actions
        Row(
          children: [
            Expanded(
              child: _SheetOutlineButton(
                icon: QtIcon.up,
                label: '提前顺序',
                enabled: widget.canMoveUp,
                onTap: widget.onMoveUp,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _SheetOutlineButton(
                icon: QtIcon.down,
                label: '延后顺序',
                enabled: widget.canMoveDown,
                onTap: widget.onMoveDown,
              ),
            ),
          ],
        ),

        if (alts.isNotEmpty) ...[
          const SizedBox(height: 14),
          const Text(
            'AI 推荐同顺路备选',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: QtColors.inkSub,
            ),
          ),
          const SizedBox(height: 8),
          for (var i = 0; i < alts.length; i++) ...[
            if (i > 0) const SizedBox(height: 7),
            Material(
              color: QtColors.surfaceSoft,
              borderRadius: BorderRadius.circular(14),
              child: InkWell(
                onTap: () => widget.onSwapAlt(i),
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: QtColors.border),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              alts[i].title,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: QtColors.ink,
                              ),
                            ),
                            if (alts[i].description != null && alts[i].description!.isNotEmpty) ...[
                              const SizedBox(height: 2),
                              Text(
                                alts[i].description!,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  color: QtColors.inkSub,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                        decoration: BoxDecoration(
                          color: QtColors.blue50,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: const Text(
                          '替换',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: QtColors.blue600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ],

        const SizedBox(height: 14),
        const Text(
          '编辑时间、花费与备注',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: QtColors.inkSub,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: _SheetTextField(
                controller: _timeCtrl,
                hintText: '时间（如 10:30）',
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _SheetTextField(
                controller: _costCtrl,
                hintText: '花费 ¥',
                keyboardType: TextInputType.number,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        _SheetTextField(
          controller: _noteCtrl,
          hintText: '个人备注（如：提前订窗边位）',
        ),
        const SizedBox(height: 12),
        QtPrimaryCta(
          label: '保存修改',
          height: 44,
          fontSize: 14,
          onPressed: () {
            final parsedCost = int.tryParse(_costCtrl.text.trim()) ?? widget.node.cost;
            widget.onSave(
              startTime: _timeCtrl.text.trim().isEmpty
                  ? widget.node.startTime
                  : _timeCtrl.text.trim(),
              cost: parsedCost < 0 ? 0 : parsedCost,
              note: _noteCtrl.text.trim(),
            );
          },
        ),
        if (widget.onDelete != null) ...[
          const SizedBox(height: 8),
          Material(
            color: QtColors.dangerBg,
            borderRadius: BorderRadius.circular(14),
            child: InkWell(
              onTap: widget.onDelete,
              borderRadius: BorderRadius.circular(14),
              child: const SizedBox(
                height: 40,
                child: Center(
                  child: Text(
                    '移除该节点',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: QtColors.danger,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// Bottom Sheet 3: Add Custom Node Sheet.
Future<void> showAddNodeSheet({
  required BuildContext context,
  required void Function({
    required String category,
    required String startTime,
    required int cost,
    required String title,
    String? description,
  }) onConfirm,
}) {
  return showQtBottomSheet<void>(
    context: context,
    title: '添加自定义节点',
    builder: (sheetCtx) => _AddNodeSheetBody(
      onConfirm: ({
        required category,
        required startTime,
        required cost,
        required title,
        description,
      }) {
        Navigator.of(sheetCtx).pop();
        onConfirm(
          category: category,
          startTime: startTime,
          cost: cost,
          title: title,
          description: description,
        );
      },
    ),
  );
}

class _AddNodeSheetBody extends StatefulWidget {
  const _AddNodeSheetBody({required this.onConfirm});

  final void Function({
    required String category,
    required String startTime,
    required int cost,
    required String title,
    String? description,
  }) onConfirm;

  @override
  State<_AddNodeSheetBody> createState() => _AddNodeSheetBodyState();
}

class _AddNodeSheetBodyState extends State<_AddNodeSheetBody> {
  String _category = 'sight';
  final _timeCtrl = TextEditingController(text: '16:00');
  final _costCtrl = TextEditingController(text: '80');
  final _titleCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  String? _error;

  static const _categories = <(String, String)>[
    ('sight', '景点'),
    ('food', '美食'),
    ('transit', '交通'),
    ('stay', '住宿'),
  ];

  @override
  void dispose() {
    _timeCtrl.dispose();
    _costCtrl.dispose();
    _titleCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final (key, label) in _categories)
              QtChip(
                label: label,
                selected: _category == key,
                onTap: () => setState(() => _category = key),
              ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _SheetTextField(
                controller: _timeCtrl,
                hintText: '时间（如 16:00）',
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _SheetTextField(
                controller: _costCtrl,
                hintText: '花费 ¥',
                keyboardType: TextInputType.number,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        _SheetTextField(
          controller: _titleCtrl,
          hintText: '地点名称（如：临海独立书店）',
        ),
        const SizedBox(height: 8),
        _SheetTextField(
          controller: _descCtrl,
          hintText: '简短亮点或理由（选填）',
        ),
        if (_error != null) ...[
          const SizedBox(height: 8),
          Text(
            _error!,
            style: const TextStyle(fontSize: 12, color: QtColors.danger),
          ),
        ],
        const SizedBox(height: 14),
        QtPrimaryCta(
          label: '添加到当日时间轴',
          height: 44,
          fontSize: 14,
          onPressed: () {
            final title = _titleCtrl.text.trim();
            if (title.isEmpty) {
              setState(() => _error = '请填写地点名称');
              return;
            }
            final rawTime = _timeCtrl.text.trim();
            final validTime = RegExp(r'^\d{1,2}:\d{2}$').hasMatch(rawTime) ? rawTime : '16:00';
            final cost = (int.tryParse(_costCtrl.text.trim()) ?? 0).clamp(0, 999999);
            final desc = _descCtrl.text.trim();
            widget.onConfirm(
              category: _category,
              startTime: validTime,
              cost: cost,
              title: title,
              description: desc.isEmpty ? null : desc,
            );
          },
        ),
      ],
    );
  }
}

class _SheetOutlineButton extends StatelessWidget {
  const _SheetOutlineButton({
    required this.icon,
    required this.label,
    required this.enabled,
    required this.onTap,
  });

  final QtIcon icon;
  final String label;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: enabled ? 1.0 : 0.45,
      child: Material(
        color: QtColors.surfaceSoft,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: enabled ? onTap : null,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            height: 38,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: QtColors.border),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                QtSvgIcon(icon, size: 13, color: QtColors.ink),
                const SizedBox(width: 5),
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
          ),
        ),
      ),
    );
  }
}

class _SheetTextField extends StatelessWidget {
  const _SheetTextField({
    required this.controller,
    required this.hintText,
    this.keyboardType,
  });

  final TextEditingController controller;
  final String hintText;
  final TextInputType? keyboardType;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: QtColors.surfaceSoft,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: QtColors.border),
      ),
      child: TextField(
        controller: controller,
        keyboardType: keyboardType,
        style: const TextStyle(fontSize: 13, color: QtColors.ink),
        decoration: InputDecoration(
          hintText: hintText,
          hintStyle: const TextStyle(fontSize: 12.5, color: QtColors.inkTertiary),
          border: InputBorder.none,
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(vertical: 11),
        ),
      ),
    );
  }
}
