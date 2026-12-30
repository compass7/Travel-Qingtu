import 'dart:async';
import 'dart:math';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qingtu_app/core/network/dio_client.dart';
import 'package:qingtu_app/core/network/sse_client.dart';
import 'package:qingtu_app/core/theme/qt_colors.dart';
import 'package:qingtu_app/core/widgets/qt_common_widgets.dart';
import 'package:qingtu_app/core/widgets/qt_icons.dart';
import 'package:qingtu_app/features/assistant/presentation/providers/assistant_providers.dart';

/// Page 06: AI Planning in Progress Screen (/generate/:jobId).
/// Subscribes to GET /v1/jobs/{id}/events (SSE) with Last-Event-ID & GET /v1/jobs/{id} gap-fill.
/// Animations match prototype CSS 1:1: dual staggered 2.6s pulseRing + 2.4s floatPlane (translateY + -3deg rotate).
class GenerationScreen extends ConsumerStatefulWidget {
  const GenerationScreen({
    required this.jobId,
    this.tripId,
    super.key,
  });

  final String jobId;
  final String? tripId;

  @override
  ConsumerState<GenerationScreen> createState() => _GenerationScreenState();
}

class _GenerationScreenState extends ConsumerState<GenerationScreen>
    with TickerProviderStateMixin {
  final _cancelToken = CancelToken();
  late final AnimationController _ringCtrl;
  late final AnimationController _floatCtrl;
  StreamSubscription<SseEvent>? _sub;
  String? _lastEventId;

  String _stageMessage = '结合季节、动线与节奏偏好，打造松弛行程…';
  int _stageIndex = 0;
  final List<(int, String, int)> _readyDays = [];
  String? _errorMessage;
  bool _canceling = false;

  bool get _isPreviewMode => widget.jobId == 'preview';

  @override
  void initState() {
    super.initState();
    _ringCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2600),
    )..repeat();
    _floatCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..repeat();

    if (_isPreviewMode) {
      _stageIndex = 2;
      _readyDays.addAll(const [
        (1, '轻盈抵达与海岸日落', 3),
        (2, '核心蓝海与临窗咖啡', 3),
      ]);
    } else {
      unawaited(_connectSse());
    }
  }

  @override
  void dispose() {
    _ringCtrl.dispose();
    _floatCtrl.dispose();
    _cancelToken.cancel();
    unawaited(_sub?.cancel());
    super.dispose();
  }

  Future<void> _connectSse() async {
    final dio = ref.read(dioProvider);
    final sse = SseClient(dio);
    setState(() => _errorMessage = null);

    _sub = sse
        .subscribe(
      path: '/v1/jobs/${widget.jobId}/events',
      lastEventId: _lastEventId,
      cancelToken: _cancelToken,
    )
        .listen(
      _handleEvent,
      onError: (_) => unawaited(_pollGapFillOrShowError()),
    );
  }

  void _handleEvent(SseEvent ev) {
    if (!mounted) return;
    if (ev.id.isNotEmpty) _lastEventId = ev.id;

    switch (ev.event) {
      case 'stage':
        final stage = ev.data['stage'] as String? ?? 'outline';
        final msg = ev.data['message'] as String? ?? _stageMessage;
        setState(() {
          _stageMessage = msg;
          _stageIndex = switch (stage) {
            'outline' => 0,
            'days' => 1,
            'verify' || 'transit' => 2,
            'budget' => 3,
            _ => _stageIndex,
          };
        });
      case 'day_ready':
        final dayNum = ev.data['day_num'] as int? ?? 1;
        final title = ev.data['title'] as String? ?? '第 $dayNum 天';
        final count = ev.data['node_count'] as int? ?? 0;
        setState(() {
          _stageIndex = _stageIndex < 1 ? 1 : _stageIndex;
          if (!_readyDays.any((d) => d.$1 == dayNum)) {
            _readyDays
              ..add((dayNum, title, count))
              ..sort((a, b) => a.$1.compareTo(b.$1));
          }
        });
      case 'done':
        final targetTripId = ev.data['trip_id'] as String? ?? widget.tripId;
        if (targetTripId != null && mounted) {
          context.go('/trips/$targetTripId');
        }
      case 'error':
        setState(() {
          _errorMessage = ev.data['message'] as String? ?? '规划过程遇到波动，请重试';
        });
    }
  }

  Future<void> _pollGapFillOrShowError() async {
    if (!mounted || _cancelToken.isCancelled) return;
    try {
      final resp = await ref.read(dioProvider).get<Map<String, dynamic>>(
            '/v1/jobs/${widget.jobId}',
          );
      final data = resp.data;
      if (data == null || !mounted) return;
      final status = data['status'] as String?;
      if (status == 'succeeded') {
        final targetTripId = data['trip_id'] as String? ?? widget.tripId;
        if (targetTripId != null) context.go('/trips/$targetTripId');
        return;
      }
      if (status == 'failed' || status == 'canceled') {
        setState(() => _errorMessage = '行程生成未完成，可点击重试或返回修改需求');
        return;
      }
      await Future<void>.delayed(const Duration(seconds: 1));
      if (mounted && !_cancelToken.isCancelled) {
        await _connectSse();
      }
    } on Object {
      if (mounted) {
        setState(() => _errorMessage = '网络连接中断，请点击重试');
      }
    }
  }

  Future<void> _cancelJob() async {
    if (_isPreviewMode) {
      if (mounted) context.go('/');
      return;
    }
    setState(() => _canceling = true);
    _cancelToken.cancel();
    try {
      await ref.read(dioProvider).post<void>('/v1/jobs/${widget.jobId}/cancel');
    } on Object {
      // Best-effort cancel
    }
    if (mounted) context.go('/');
  }

  Widget _buildPulseRing({
    required double diameter,
    required Color borderColor,
    required double phaseDelay,
  }) {
    return AnimatedBuilder(
      animation: _ringCtrl,
      builder: (_, _) {
        final raw = (_ringCtrl.value + phaseDelay) % 1.0;
        final eased = Curves.easeOut.transform(raw);
        final scale = 0.92 + (1.24 - 0.92) * eased;
        final opacity = raw <= 0.7
            ? 0.9 - (0.75 * (raw / 0.7))
            : 0.15 * (1.0 - (raw - 0.7) / 0.3);
        return Opacity(
          opacity: opacity.clamp(0.0, 1.0),
          child: Transform.scale(
            scale: scale,
            child: Container(
              width: diameter,
              height: diameter,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: borderColor, width: 1.5),
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final draft = ref.watch(draftIntentProvider);
    final rawDest = (draft.destination != null && draft.destination!.trim().isNotEmpty)
        ? draft.destination!.trim()
        : '冲绳';
    final cityShort = rawDest.split('·').last.trim();
    final daysCount = draft.daysCount ?? 4;
    final companions = draft.companions ?? '情侣双人';
    final rhythm = draft.rhythm ?? '松弛慢游';
    final budget = draft.budget ?? 8000;
    final sourceLabel = draft.inputSource == 'voice' ? '语音' : '文字';

    final steps = <String>[
      '理解你的$sourceLabel隐含偏好（不早起 · 顺路）',
      '筛选「$cityShort」低拥挤度景点与本地口碑餐馆',
      '计算 $daysCount 日最优地理动线与真实交通衔接',
      '平衡 ¥${formatYen(budget)} 预算并预置备选点位',
    ];

    final previewCards = <({String k, String v})>[
      if (_readyDays.isNotEmpty)
        for (final day in _readyDays.take(2))
          (k: 'DAY ${day.$1} 已编排 · ${day.$3} 站', v: day.$2)
      else ...[
        const (k: 'DAY 1 编排中', v: '轻盈抵达与核心初遇'),
        const (k: 'DAY 2 待优化', v: '精选风味与动线串联'),
      ],
    ];

    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(0, -0.48),
            radius: 0.95,
            stops: [0.0, 0.58, 1.0],
            colors: [
              Color(0xFFE3F3FF),
              Color(0xFFF5FAFE),
              Color(0xFFFFFFFF),
            ],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                child: Align(
                  alignment: Alignment.centerRight,
                  child: QtNavTextButton(
                    label: _canceling ? '取消中…' : '取消',
                    onTap: _canceling ? () {} : _cancelJob,
                  ),
                ),
              ),
              Expanded(
                child: Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(24, 6, 24, 32),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // 118px dual staggered pulseRing + 68px floating & tilting bird core
                        SizedBox(
                          width: 146,
                          height: 146,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              _buildPulseRing(
                                diameter: 118,
                                borderColor: const Color(0x3838A3F1),
                                phaseDelay: 0,
                              ),
                              _buildPulseRing(
                                diameter: 90,
                                borderColor: const Color(0x5738A3F1),
                                phaseDelay: 0.7 / 2.6,
                              ),
                              AnimatedBuilder(
                                animation: _floatCtrl,
                                builder: (_, child) {
                                  final wave = 0.5 - 0.5 * cos(_floatCtrl.value * 2 * pi);
                                  final dy = -6.0 * wave;
                                  final angle = (-3.0 * pi / 180.0) * wave;
                                  return Transform.translate(
                                    offset: Offset(0, dy),
                                    child: Transform.rotate(
                                      angle: angle,
                                      child: child,
                                    ),
                                  );
                                },
                                child: Container(
                                  width: 68,
                                  height: 68,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(22),
                                    gradient: QtColors.orbGradient,
                                    boxShadow: const [
                                      BoxShadow(
                                        color: Color(0x7A38A3F1),
                                        blurRadius: 32,
                                        spreadRadius: -6,
                                        offset: Offset(0, 14),
                                      ),
                                    ],
                                  ),
                                  alignment: Alignment.center,
                                  child: const QtSvgIcon(
                                    QtIcon.birdPlane,
                                    size: 44,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),

                        Text(
                          'AI 正在规划你的$cityShort之行',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            color: QtColors.ink,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          _stageMessage,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 13.5,
                            color: QtColors.inkSub,
                          ),
                        ),
                        const SizedBox(height: 18),

                        // 4 parameter pills
                        Wrap(
                          alignment: WrapAlignment.center,
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            for (final tag in [
                              '$daysCount 天行程',
                              companions,
                              rhythm,
                              '¥${formatYen(budget)}',
                            ])
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
                                decoration: BoxDecoration(
                                  color: const Color(0xEBFFFFFF),
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(color: QtColors.blue100),
                                ),
                                child: Text(
                                  tag,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: QtColors.blue700,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 20),

                        // Step progress card
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                          decoration: BoxDecoration(
                            color: const Color(0xEBFFFFFF),
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: QtColors.border),
                            boxShadow: QtColors.cardShadow,
                          ),
                          child: Column(
                            children: [
                              for (var i = 0; i < steps.length; i++) ...[
                                if (i > 0) const SizedBox(height: 13),
                                _GenStepRow(
                                  label: steps[i],
                                  isDone: i < _stageIndex,
                                  isActive: i == _stageIndex,
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),

                        // 2-column live day preview cards
                        Row(
                          children: [
                            for (var i = 0; i < previewCards.length; i++) ...[
                              if (i > 0) const SizedBox(width: 8),
                              Expanded(
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 11,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xD9FFFFFF),
                                    borderRadius: BorderRadius.circular(13),
                                    border: Border.all(color: QtColors.blue100),
                                  ),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        previewCards[i].k,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                          color: QtColors.blue600,
                                        ),
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        previewCards[i].v,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                          color: QtColors.ink,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),

                        if (_errorMessage != null) ...[
                          const SizedBox(height: 18),
                          Text(
                            _errorMessage!,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 13,
                              color: QtColors.danger,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: QtSecondaryCta(
                                  label: '返回修改',
                                  onPressed: () => context.go('/assistant/confirm'),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: QtPrimaryCta(
                                  label: '重试连接',
                                  height: 48,
                                  fontSize: 14.5,
                                  onPressed: _connectSse,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GenStepRow extends StatelessWidget {
  const _GenStepRow({
    required this.label,
    required this.isDone,
    required this.isActive,
  });

  final String label;
  final bool isDone;
  final bool isActive;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 21,
          height: 21,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: isDone
                ? QtColors.blue500
                : isActive
                    ? QtColors.blue100
                    : QtColors.blue50,
            border: Border.all(
              color: isDone || isActive ? QtColors.blue500 : QtColors.blue200,
              width: 1.5,
            ),
            boxShadow: isActive
                ? const [
                    BoxShadow(
                      color: Color(0x2938A3F1),
                      spreadRadius: 3,
                    ),
                  ]
                : null,
          ),
          alignment: Alignment.center,
          child: isDone
              ? const QtSvgIcon(QtIcon.check, size: 12, color: Colors.white)
              : null,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: isActive ? FontWeight.w600 : FontWeight.w400,
              color: isActive
                  ? QtColors.ink
                  : isDone
                      ? QtColors.inkSub
                      : QtColors.inkTertiary,
            ),
          ),
        ),
      ],
    );
  }
}
