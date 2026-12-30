import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qingtu_app/core/network/app_error.dart';
import 'package:qingtu_app/core/theme/qt_colors.dart';
import 'package:qingtu_app/core/widgets/qt_common_widgets.dart';
import 'package:qingtu_app/core/widgets/qt_icons.dart';
import 'package:qingtu_app/features/profile/domain/profile_models.dart';
import 'package:qingtu_app/features/profile/presentation/providers/profile_providers.dart';
import 'package:qingtu_app/features/trips/domain/trip_models.dart';
import 'package:qingtu_app/features/trips/presentation/providers/trip_providers.dart';
import 'package:qingtu_app/features/trips/presentation/widgets/trip_sheets.dart';

/// Page 07: Day-by-Day Trip Detail Screen (/trips/:id).
/// Matches prototype: gradient header card, 2-line day tabs, pace summary bar,
/// 2-column glacier timeline, 3 bottom sheets (node edit, add node, share text),
/// and frosted bottom AI follow-up tweak composer.
class TripDetailScreen extends ConsumerStatefulWidget {
  const TripDetailScreen({
    required this.tripId,
    super.key,
  });

  final String tripId;

  @override
  ConsumerState<TripDetailScreen> createState() => _TripDetailScreenState();
}

class _TripDetailScreenState extends ConsumerState<TripDetailScreen> {
  final _aiEditCtrl = TextEditingController();
  int _selectedDayIdx = 0;
  bool _applyingAiEdit = false;

  @override
  void dispose() {
    _aiEditCtrl.dispose();
    super.dispose();
  }

  void _showSnack(String message, {SnackBarAction? action}) {
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 3),
          action: action,
        ),
      );
  }

  Future<void> _openShareSheet(TripDetailModel trip) async {
    var text = buildFallbackExportText(trip);
    try {
      final serverText = await ref.read(tripRepositoryProvider).exportTripText(trip.id);
      if (serverText.trim().isNotEmpty) text = serverText;
    } on AppError {
      // Fall back to formatted client text if export endpoint fails transiently.
    }
    if (!mounted) return;
    await showShareTripSheet(
      context: context,
      exportText: text,
      onCopy: () {
        unawaited(Clipboard.setData(ClipboardData(text: text)));
        if (mounted) _showSnack('完整行程文本已复制到剪贴板');
      },
    );
  }

  Future<void> _submitAiEdit(TripDayModel day) async {
    final instruction = _aiEditCtrl.text.trim();
    if (instruction.isEmpty || _applyingAiEdit) return;
    setState(() => _applyingAiEdit = true);
    _aiEditCtrl.clear();

    try {
      final undoToken = await ref
          .read(tripDetailProvider(widget.tripId).notifier)
          .applyAiEdit(dayNum: day.dayNum, instruction: instruction);
      if (!mounted) return;
      _showSnack(
        '已微调 Day ${day.dayNum} 行程',
        action: undoToken == null
            ? null
            : SnackBarAction(
                label: '撤销',
                onPressed: () =>
                    ref.read(tripDetailProvider(widget.tripId).notifier).undoAiEdit(undoToken),
              ),
      );
    } on AppError catch (err) {
      if (mounted) _showSnack(err.message);
    } finally {
      if (mounted) setState(() => _applyingAiEdit = false);
    }
  }

  Future<void> _runNodeAction(Future<void> Function() action, String successMsg) async {
    try {
      await action();
      if (mounted) _showSnack(successMsg);
    } on AppError catch (err) {
      if (mounted) _showSnack(err.message);
    }
  }

  Future<void> _reorderNode(TripDayModel day, int index, int delta) async {
    final nextIdx = index + delta;
    if (nextIdx < 0 || nextIdx >= day.nodes.length) return;
    final ids = day.nodes.map((n) => n.id).toList();
    final item = ids.removeAt(index);
    ids.insert(nextIdx, item);
    await _runNodeAction(
      () => ref
          .read(tripDetailProvider(widget.tripId).notifier)
          .reorderNodes(dayNum: day.dayNum, nodeIds: ids),
      delta < 0 ? '已将节点顺序提前' : '已将节点顺序延后',
    );
  }

  Future<void> _openNodeEdit(TripDayModel day, int index) async {
    final node = day.nodes[index];
    await showNodeEditSheet(
      context: context,
      node: node,
      nodeIndex: index,
      totalNodes: day.nodes.length,
      onMoveUp: () => unawaited(_reorderNode(day, index, -1)),
      onMoveDown: () => unawaited(_reorderNode(day, index, 1)),
      onSwapAlt: (altIndex) => unawaited(
        _runNodeAction(
          () => ref
              .read(tripDetailProvider(widget.tripId).notifier)
              .swapAlternative(nodeId: node.id, altIndex: altIndex),
          '已替换为备选方案',
        ),
      ),
      onSave: ({required startTime, required cost, required note}) => unawaited(
        _runNodeAction(
          () => ref.read(tripDetailProvider(widget.tripId).notifier).updateNodeFields(
                nodeId: node.id,
                startTime: startTime,
                cost: cost,
                note: note,
              ),
          '已保存节点微调',
        ),
      ),
      onDelete: day.nodes.length > 1
          ? () => unawaited(
                _runNodeAction(
                  () => ref
                      .read(tripDetailProvider(widget.tripId).notifier)
                      .deleteNode(node.id),
                  '已删除「${node.title}」',
                ),
              )
          : null,
    );
  }

  Future<void> _openAddNode(TripDayModel day) async {
    await showAddNodeSheet(
      context: context,
      onConfirm: ({
        required category,
        required startTime,
        required cost,
        required title,
        description,
      }) =>
          unawaited(
        _runNodeAction(
          () => ref.read(tripDetailProvider(widget.tripId).notifier).createNode(
                dayNum: day.dayNum,
                startTime: startTime,
                category: category,
                title: title,
                description: description,
                durationMin: 90,
                cost: cost,
              ),
          '已添加「$title」到 Day ${day.dayNum}',
        ),
      ),
    );
  }

  Future<void> _toggleBookmarkTrip(TripDetailModel trip) async {
    final key = 'trip-${trip.id}';
    final inspirations = ref.read(savedInspirationsProvider);
    final existing = inspirations.where((e) => e.templateKey == key).toList();
    if (existing.isNotEmpty) {
      await ref.read(savedInspirationsProvider.notifier).removeById(existing.first.id);
      if (mounted) _showSnack('已取消收藏「${trip.destination}」');
      return;
    }

    final artKey = trip.destination.contains('大理')
        ? 'dali'
        : trip.destination.contains('京都')
            ? 'kyoto'
            : trip.destination.contains('阿勒泰')
                ? 'altay'
                : 'custom';
    final tagline = trip.tagline?.trim();
    await ref.read(savedInspirationsProvider.notifier).addInspiration(
          SavedInspiration(
            id: key,
            templateKey: key,
            destination: trip.destination,
            daysCount: trip.daysCount,
            budget: trip.budget,
            companions: trip.companions,
            rhythm: trip.rhythm,
            artKey: artKey,
            tagline: (tagline != null && tagline.isNotEmpty)
                ? tagline
                : '${trip.daysCount}天${trip.rhythm}精选路线',
            styles: trip.styles,
            coverImageUrl: trip.coverImageUrl,
            thumbImageUrl: trip.thumbImageUrl,
          ),
        );
    if (mounted) _showSnack('已收藏「${trip.destination}」到我的灵感路线');
  }

  @override
  Widget build(BuildContext context) {
    final tripState = ref.watch(tripDetailProvider(widget.tripId));
    final loadedTrip = tripState.value;
    final isBookmarked = loadedTrip != null &&
        ref.watch(savedInspirationsProvider).any(
              (e) => e.templateKey == 'trip-${loadedTrip.id}',
            );

    return Scaffold(
      backgroundColor: QtColors.canvas,
      body: Stack(
        children: [
          Column(
            children: [
              QtAppNav(
                title: '专属行程详情',
                leading: QtNavIconButton(
                  icon: QtIcon.back,
                  semanticLabel: '返回我的行程',
                  onTap: () {
                    ScaffoldMessenger.of(context).clearSnackBars();
                    if (context.canPop()) {
                      context.pop();
                    } else {
                      context.go('/');
                    }
                  },
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    QtNavIconButton(
                      icon: QtIcon.bookmark,
                      semanticLabel: isBookmarked ? '取消收藏该行程' : '收藏到我的灵感',
                      iconColor: isBookmarked ? QtColors.blue600 : null,
                      onTap: loadedTrip == null
                          ? () {}
                          : () => unawaited(_toggleBookmarkTrip(loadedTrip)),
                    ),
                    const SizedBox(width: 7),
                    QtNavIconButton(
                      icon: QtIcon.map,
                      semanticLabel: '查看路线与预算总览',
                      onTap: () {
                        ScaffoldMessenger.of(context).clearSnackBars();
                        final targetId = loadedTrip?.id ?? widget.tripId;
                        unawaited(context.push('/trips/$targetId/overview'));
                      },
                    ),
                    const SizedBox(width: 7),
                    QtNavIconButton(
                      icon: QtIcon.share,
                      semanticLabel: '导出行程文本',
                      onTap: loadedTrip == null ? () {} : () => unawaited(_openShareSheet(loadedTrip)),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: switch (tripState) {
                  AsyncLoading() => const Center(child: CircularProgressIndicator()),
                  AsyncError(:final error) => Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text('$error', textAlign: TextAlign.center),
                            const SizedBox(height: 14),
                            SizedBox(
                              width: 140,
                              child: QtPrimaryCta(
                                label: '重新加载',
                                height: 42,
                                fontSize: 13.5,
                                onPressed: () =>
                                    ref.read(tripDetailProvider(widget.tripId).notifier).refresh(),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  AsyncData(:final value) when value.days.isEmpty =>
                    const Center(child: Text('暂无日程数据')),
                  AsyncData(:final value) => _buildContent(context, value),
                },
              ),
            ],
          ),

          if (loadedTrip != null && loadedTrip.days.isNotEmpty)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: QtBottomDock(
                padding: const EdgeInsets.fromLTRB(18, 8, 18, 18),
                child: QtPillComposer(
                  controller: _aiEditCtrl,
                  hintText: '告诉 AI 怎么微调今天（如：加一家咖啡馆）…',
                  sendIcon: QtIcon.sparkle,
                  sendSemanticLabel: '提交 AI 局部微调',
                  sending: _applyingAiEdit,
                  onVoiceTap: () => unawaited(context.push('/assistant/voice')),
                  onSubmit: () {
                    final safeIdx = _selectedDayIdx.clamp(0, loadedTrip.days.length - 1);
                    unawaited(_submitAiEdit(loadedTrip.days[safeIdx]));
                  },
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildContent(BuildContext context, TripDetailModel trip) {
    final safeIdx = _selectedDayIdx.clamp(0, trip.days.length - 1);
    final currentDay = trip.days[safeIdx];
    final total = trip.computedTotalCost;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 114),
      children: [
        // Gradient Detail Header Card
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            gradient: QtColors.headerCardGradient,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: const Color(0x2938A3F1)),
            boxShadow: QtColors.cardShadow,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      trip.destination,
                      style: const TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.3,
                        color: QtColors.ink,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4.5),
                    decoration: BoxDecoration(
                      color: QtColors.blue100,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      formatDateRange(trip.startDate, trip.daysCount),
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: QtColors.blue700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 5),
              Text(
                trip.tagline ?? '${trip.daysCount} 天 · ${trip.rhythm} 专属定制路线',
                style: const TextStyle(
                  fontSize: 13,
                  height: 1.45,
                  color: QtColors.inkSub,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  QtMetaPill(label: '${trip.daysCount} 天 · ${trip.rhythm}', accent: true),
                  QtMetaPill(label: trip.companions),
                  QtMetaPill(label: '已估 ¥${formatYen(total)}'),
                ],
              ),
              const SizedBox(height: 10),
              Material(
                color: const Color(0xE6FFFFFF),
                borderRadius: BorderRadius.circular(11),
                child: InkWell(
                  onTap: () => unawaited(context.push('/trips/${trip.id}/overview')),
                  borderRadius: BorderRadius.circular(11),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(11),
                      border: Border.all(color: QtColors.blue100),
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            QtSvgIcon(QtIcon.map, size: 15.5, color: QtColors.blue700),
                            SizedBox(width: 6),
                            Text(
                              '查看路线示意图与预算占比',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: QtColors.blue700,
                              ),
                            ),
                          ],
                        ),
                        QtSvgIcon(QtIcon.arrowRight, size: 15.5, color: QtColors.blue700),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // 2-Line Day Tabs (adapts height cleanly to 1.25x accessibility text scale)
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (var idx = 0; idx < trip.days.length; idx++) ...[
                if (idx > 0) const SizedBox(width: 7),
                Builder(
                  builder: (_) {
                    final d = trip.days[idx];
                    final active = idx == safeIdx;
                    final shortTitle = d.title.length > 7 ? d.title.substring(0, 7) : d.title;
                    return GestureDetector(
                      onTap: () => setState(() => _selectedDayIdx = idx),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        constraints: const BoxConstraints(minWidth: 90),
                        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
                        decoration: BoxDecoration(
                          color: active ? null : QtColors.surface,
                          gradient: active ? QtColors.primaryGradient : null,
                          borderRadius: BorderRadius.circular(14),
                          border: active ? null : Border.all(color: QtColors.border),
                          boxShadow: active
                              ? const [
                                  BoxShadow(
                                    color: Color(0x7338A3F1),
                                    blurRadius: 18,
                                    spreadRadius: -6,
                                    offset: Offset(0, 8),
                                  ),
                                ]
                              : null,
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'DAY ${d.dayNum}',
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w600,
                                color: active ? const Color(0xCCFFFFFF) : QtColors.inkSub,
                              ),
                            ),
                            const SizedBox(height: 1),
                            Text(
                              shortTitle,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: active ? Colors.white : QtColors.ink,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 10),

        // Day Pace Summary Row + Shuffle Button
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: QtColors.blue50,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: QtColors.blue100),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  currentDay.paceNote ??
                      '${trip.rhythm} · ${currentDay.nodes.length} 个精选点位 · 顺路少折返',
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: QtColors.blue700,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Material(
                color: const Color(0xE0FFFFFF),
                borderRadius: BorderRadius.circular(999),
                child: InkWell(
                  onTap: () => unawaited(
                    _runNodeAction(
                      () => ref
                          .read(tripDetailProvider(widget.tripId).notifier)
                          .shuffleDay(currentDay.dayNum),
                      '已为 Day ${currentDay.dayNum} 更换一套灵感',
                    ),
                  ),
                  borderRadius: BorderRadius.circular(999),
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        QtSvgIcon(QtIcon.refresh, size: 11.5, color: QtColors.blue600),
                        SizedBox(width: 4),
                        Text(
                          '换灵感',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: QtColors.blue600,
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
        const SizedBox(height: 14),

        // 2-Column Glacier Timeline
        for (var i = 0; i < currentDay.nodes.length; i++)
          _TimelineNodeRow(
            node: currentDay.nodes[i],
            isLast: i == currentDay.nodes.length - 1,
            onEditTap: () => unawaited(_openNodeEdit(currentDay, i)),
          ),

        // Dashed Add Custom Node Button
        const SizedBox(height: 4),
        Material(
          color: const Color(0xB3FFFFFF),
          borderRadius: BorderRadius.circular(18),
          child: InkWell(
            onTap: () => unawaited(_openAddNode(currentDay)),
            borderRadius: BorderRadius.circular(18),
            child: const CustomPaint(
              painter: _DashedRRectPainter(
                color: QtColors.blue200,
                radius: 18,
                strokeWidth: 1.5,
              ),
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    QtSvgIcon(QtIcon.plus, size: 15, color: QtColors.blue600),
                    SizedBox(width: 6),
                    Text(
                      '添加自定义节点',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: QtColors.blue600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _TimelineNodeRow extends StatelessWidget {
  const _TimelineNodeRow({
    required this.node,
    required this.isLast,
    required this.onEditTap,
  });

  final TripNodeModel node;
  final bool isLast;
  final VoidCallback onEditTap;

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Left 48px time + dot + gradient line
          SizedBox(
            width: 48,
            child: Column(
              children: [
                const SizedBox(height: 3),
                Text(
                  node.startTime,
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.visible,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: QtColors.blue700,
                  ),
                ),
                const SizedBox(height: 5),
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white,
                    border: Border.all(color: QtColors.blue500, width: 3),
                    boxShadow: const [
                      BoxShadow(color: QtColors.blue100, spreadRadius: 3),
                    ],
                  ),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 2,
                      margin: const EdgeInsets.only(top: 4),
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [QtColors.blue200, Color(0x59BFE3FD)],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 10),

          // Right card + transit connector
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 7),
                  padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
                  decoration: BoxDecoration(
                    color: QtColors.surface,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: QtColors.border),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x141F87D8),
                        blurRadius: 14,
                        spreadRadius: -6,
                        offset: Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          QtCategoryTag(category: node.category),
                          if (!node.verified) ...[
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: QtColors.foodBg,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: const Text(
                                'AI 推荐·请核实',
                                style: TextStyle(
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w600,
                                  color: QtColors.warning,
                                ),
                              ),
                            ),
                          ],
                          const Spacer(),
                          Semantics(
                            button: true,
                            label: '微调 ${node.title}',
                            child: Material(
                              color: QtColors.surfaceSoft,
                              borderRadius: BorderRadius.circular(999),
                              child: InkWell(
                                onTap: onEditTap,
                                borderRadius: BorderRadius.circular(999),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(999),
                                    border: Border.all(color: QtColors.border),
                                  ),
                                  child: const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      QtSvgIcon(
                                        QtIcon.sliders,
                                        size: 11.5,
                                        color: QtColors.inkSub,
                                      ),
                                      SizedBox(width: 3),
                                      Text(
                                        '微调',
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w500,
                                          color: QtColors.inkSub,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        node.title,
                        style: const TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                          color: QtColors.ink,
                        ),
                      ),
                      if (node.description != null && node.description!.isNotEmpty) ...[
                        const SizedBox(height: 3),
                        Text(
                          node.description!,
                          style: const TextStyle(
                            fontSize: 13,
                            height: 1.48,
                            color: QtColors.inkSub,
                          ),
                        ),
                      ],
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          const QtSvgIcon(QtIcon.clock, size: 13, color: QtColors.inkTertiary),
                          const SizedBox(width: 4),
                          Text(
                            formatDurationMin(node.durationMin),
                            style: const TextStyle(fontSize: 12, color: QtColors.inkTertiary),
                          ),
                          const SizedBox(width: 12),
                          const QtSvgIcon(QtIcon.wallet, size: 13, color: QtColors.inkTertiary),
                          const SizedBox(width: 4),
                          Text(
                            node.cost > 0 ? '约 ¥${formatYen(node.cost)}' : '免费',
                            style: const TextStyle(fontSize: 12, color: QtColors.inkTertiary),
                          ),
                        ],
                      ),
                      if (node.note != null && node.note!.isNotEmpty) ...[
                        const SizedBox(height: 7),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                          decoration: BoxDecoration(
                            color: QtColors.blue50,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            children: [
                              const QtSvgIcon(QtIcon.note, size: 12, color: QtColors.blue700),
                              const SizedBox(width: 5),
                              Expanded(
                                child: Text(
                                  node.note!,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: QtColors.blue700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (!isLast && node.transitToNext != null && node.transitToNext!.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(left: 4, bottom: 9),
                    child: CustomPaint(
                      painter: const _DashedRRectPainter(
                        color: QtColors.blue200,
                        radius: 999,
                        strokeWidth: 1,
                      ),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3.5),
                        decoration: BoxDecoration(
                          color: const Color(0xCCFFFFFF),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const QtSvgIcon(QtIcon.walk, size: 11, color: QtColors.inkSub),
                            const SizedBox(width: 5),
                            Text(
                              '${node.transitToNext}${node.transitEstimated ? '（估算）' : ''}',
                              style: const TextStyle(
                                fontSize: 10.5,
                                color: QtColors.inkSub,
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
        ],
      ),
    );
  }
}

/// Draws a clean dashed rounded rectangle border matching CSS `border: dashed`.
class _DashedRRectPainter extends CustomPainter {
  const _DashedRRectPainter({
    required this.color,
    required this.radius,
    required this.strokeWidth,
  });

  final Color color;
  final double radius;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke;

    final rrect = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(radius.clamp(0, size.height / 2)),
    );
    final path = Path()..addRRect(rrect);
    const dashLen = 5.0;
    const gapLen = 4.0;
    for (final metric in path.computeMetrics()) {
      var dist = 0.0;
      while (dist < metric.length) {
        final next = (dist + dashLen).clamp(0.0, metric.length);
        canvas.drawPath(metric.extractPath(dist, next), paint);
        dist += dashLen + gapLen;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedRRectPainter oldDelegate) =>
      oldDelegate.color != color ||
      oldDelegate.radius != radius ||
      oldDelegate.strokeWidth != strokeWidth;
}
