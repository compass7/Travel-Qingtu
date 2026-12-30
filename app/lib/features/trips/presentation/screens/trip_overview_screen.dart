import 'dart:async';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qingtu_app/core/network/app_error.dart';
import 'package:qingtu_app/core/theme/qt_colors.dart';
import 'package:qingtu_app/core/widgets/qt_common_widgets.dart';
import 'package:qingtu_app/core/widgets/qt_icons.dart';
import 'package:qingtu_app/features/trips/domain/trip_models.dart';
import 'package:qingtu_app/features/trips/presentation/providers/trip_providers.dart';
import 'package:qingtu_app/features/trips/presentation/widgets/trip_sheets.dart';

/// Page 08: Route Schematic & 4-Color Budget Donut Overview Screen (/trips/:id/overview).
class TripOverviewScreen extends ConsumerStatefulWidget {
  const TripOverviewScreen({
    required this.tripId,
    super.key,
  });

  final String tripId;

  @override
  ConsumerState<TripOverviewScreen> createState() => _TripOverviewScreenState();
}

class _TripOverviewScreenState extends ConsumerState<TripOverviewScreen> {
  int _selectedDayIdx = 0;
  int _selectedPinIdx = 0;

  void _showSnack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  Future<void> _openShareSheet(TripDetailModel trip) async {
    var text = buildFallbackExportText(trip);
    try {
      final serverText = await ref.read(tripRepositoryProvider).exportTripText(trip.id);
      if (serverText.trim().isNotEmpty) text = serverText;
    } on AppError {
      // Fallback to local formatted itinerary text.
    }
    if (!mounted) return;
    await showShareTripSheet(
      context: context,
      exportText: text,
      onCopy: () {
        unawaited(Clipboard.setData(ClipboardData(text: text)));
        _showSnack('完整行程文本已复制到剪贴板');
      },
    );
  }

  Future<void> _openSocialShare(TripDetailModel trip) async {
    await showSocialShareSheet(
      context: context,
      trip: trip,
      onNotify: _showSnack,
    );
  }

  @override
  Widget build(BuildContext context) {
    final tripState = ref.watch(tripDetailProvider(widget.tripId));
    final loadedTrip = tripState.value;

    return Scaffold(
      backgroundColor: QtColors.canvas,
      body: Stack(
        children: [
          Column(
            children: [
              QtAppNav(
                title: '路线与预算总览',
                leading: QtNavIconButton(
                  icon: QtIcon.back,
                  semanticLabel: '返回详情',
                  onTap: () {
                    if (context.canPop()) {
                      context.pop();
                    } else {
                      final targetId = loadedTrip?.id ?? widget.tripId;
                      context.go('/trips/$targetId');
                    }
                  },
                ),
                trailing: QtNavIconButton(
                  icon: QtIcon.share,
                  semanticLabel: '分享行程',
                  onTap: loadedTrip == null
                      ? () {}
                      : () => unawaited(_openSocialShare(loadedTrip)),
                ),
              ),
              Expanded(
                child: switch (tripState) {
                  AsyncLoading() => const Center(child: CircularProgressIndicator()),
                  AsyncError(:final error) => Center(child: Text('$error')),
                  AsyncData(:final value) when value.days.isEmpty =>
                    const Center(child: Text('暂无路线数据')),
                  AsyncData(:final value) => _buildOverview(context, value),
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
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 18),
                child: Row(
                  children: [
                    Expanded(
                      flex: 12,
                      child: QtPrimaryCta(
                        label: '导出完整行程',
                        icon: QtIcon.download,
                        height: 48,
                        fontSize: 14.5,
                        onPressed: () => unawaited(_openShareSheet(loadedTrip)),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 8,
                      child: QtSecondaryCta(
                        label: '分享',
                        icon: QtIcon.share,
                        height: 48,
                        fontSize: 14.5,
                        onPressed: () => unawaited(_openSocialShare(loadedTrip)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildOverview(BuildContext context, TripDetailModel trip) {
    final safeDayIdx = _selectedDayIdx.clamp(0, trip.days.length - 1);
    final day = trip.days[safeDayIdx];
    final nodes = day.nodes;
    final activePin = nodes.isEmpty ? 0 : _selectedPinIdx.clamp(0, nodes.length - 1);
    final focusedNode = nodes.isEmpty ? null : nodes[activePin];

    final breakdown = trip.categoryCostBreakdown;
    final total = trip.computedTotalCost;
    final balance = trip.budget - total;

    final segments = <({String key, String label, Color color, int amount})>[
      (key: 'stay', label: '住宿', color: QtColors.stayChart, amount: breakdown['stay'] ?? 0),
      (key: 'food', label: '美食', color: QtColors.foodChart, amount: breakdown['food'] ?? 0),
      (key: 'sight', label: '景点', color: QtColors.sightChart, amount: breakdown['sight'] ?? 0),
      (
        key: 'transit',
        label: '交通',
        color: QtColors.transitChart,
        amount: breakdown['transit'] ?? 0,
      ),
    ];

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 108),
      children: [
        // 1. Interactive Glacier Route Map Card
        Container(
          decoration: BoxDecoration(
            color: QtColors.surface,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: const Color(0x2938A3F1)),
            boxShadow: QtColors.cardShadow,
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              SizedBox(
                height: 214,
                width: double.infinity,
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final size = Size(constraints.maxWidth, constraints.maxHeight);
                    final points = _computePinPoints(nodes, size);

                    return Stack(
                      children: [
                        Positioned.fill(
                          child: CustomPaint(
                            painter: _GlacierRouteMapPainter(points: points),
                          ),
                        ),
                        // Interactive tappable numbered pins (inactive first, active pin ALWAYS on top)
                        for (final i in [
                          for (var idx = 0; idx < points.length; idx++)
                            if (idx != activePin) idx,
                          if (points.isNotEmpty) activePin,
                        ])
                          Positioned(
                            left: points[i].dx - 20,
                            top: points[i].dy - 20,
                            child: Semantics(
                              button: true,
                              selected: i == activePin,
                              label: '第 ${i + 1} 站 ${nodes[i].title}',
                              child: GestureDetector(
                                onTap: () => setState(() => _selectedPinIdx = i),
                                child: SizedBox(
                                  width: 40,
                                  height: 40,
                                  child: Center(
                                    child: Stack(
                                      alignment: Alignment.center,
                                      children: [
                                        if (i == activePin)
                                          Container(
                                            width: 36,
                                            height: 36,
                                            decoration: const BoxDecoration(
                                              shape: BoxShape.circle,
                                              color: Color(0x3338A3F1),
                                            ),
                                          ),
                                        Container(
                                          width: i == activePin ? 26 : 22,
                                          height: i == activePin ? 26 : 22,
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            color: i == activePin
                                                ? QtColors.blue500
                                                : Colors.white,
                                            border: Border.all(
                                              color: QtColors.blue500,
                                              width: 2.5,
                                            ),
                                          ),
                                          alignment: Alignment.center,
                                          child: Text(
                                            '${i + 1}',
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w700,
                                              color: i == activePin
                                                  ? Colors.white
                                                  : QtColors.blue600,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        // Top overlay glass badges
                        Positioned(
                          top: 10,
                          left: 12,
                          right: 12,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              QtGlassPill(label: 'DAY ${day.dayNum} 动线图'),
                              const SizedBox(width: 8),
                              Flexible(
                                child: QtGlassPill(label: day.distanceNote ?? '顺路不折返'),
                              ),
                            ],
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
              if (focusedNode != null)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 12),
                  decoration: const BoxDecoration(
                    border: Border(top: BorderSide(color: QtColors.border)),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '第 ${activePin + 1} 站 · ${focusedNode.title}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w700,
                                color: QtColors.ink,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              '${focusedNode.startTime} · ${formatDurationMin(focusedNode.durationMin)} · ${focusedNode.cost > 0 ? '约 ¥${formatYen(focusedNode.cost)}' : '免费'}',
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: QtColors.inkSub,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      QtCategoryTag(category: focusedNode.category),
                    ],
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // 2. Budget Breakdown Card with 4-Color Donut Chart
        QtCard(
          padding: const EdgeInsets.all(16),
          radius: 22,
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
                          QtIcon.wallet,
                          size: 14.5,
                          color: QtColors.blue600,
                        ),
                      ),
                      const SizedBox(width: 7),
                      const Text(
                        'AI 预算拆解',
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          color: QtColors.ink,
                        ),
                      ),
                    ],
                  ),
                  Text(
                    '目标 ¥${formatYen(trip.budget)}',
                    style: const TextStyle(fontSize: 12, color: QtColors.inkTertiary),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  SizedBox(
                    width: 88,
                    height: 88,
                    child: CustomPaint(
                      painter: _BudgetDonutPainter(
                        segments: [
                          for (final s in segments) (color: s.color, amount: s.amount),
                        ],
                        total: total,
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      children: [
                        for (var i = 0; i < segments.length; i++) ...[
                          if (i > 0) const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 9,
                                    height: 9,
                                    decoration: BoxDecoration(
                                      color: segments[i].color,
                                      borderRadius: BorderRadius.circular(3),
                                    ),
                                  ),
                                  const SizedBox(width: 7),
                                  Text(
                                    segments[i].label,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      color: QtColors.inkSub,
                                    ),
                                  ),
                                ],
                              ),
                              Text(
                                '¥${formatYen(segments[i].amount)}',
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: QtColors.ink,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: QtColors.blue50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: QtColors.blue100),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(top: 2),
                      child: QtSvgIcon(QtIcon.sparkle, size: 15, color: QtColors.blue700),
                    ),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Text.rich(
                        TextSpan(
                          style: const TextStyle(
                            fontSize: 13,
                            height: 1.5,
                            color: QtColors.blue700,
                          ),
                          children: [
                            const TextSpan(text: '当前已排行程预计花费 '),
                            TextSpan(
                              text: '¥${formatYen(total)}',
                              style: const TextStyle(fontWeight: FontWeight.w700),
                            ),
                            if (balance >= 0) ...[
                              const TextSpan(text: '，距离你的目标预算还结余 '),
                              TextSpan(
                                text: '¥${formatYen(balance)}',
                                style: const TextStyle(fontWeight: FontWeight.w700),
                              ),
                              const TextSpan(text: '，适合预留伴手礼或弹性体验。'),
                            ] else ...[
                              const TextSpan(text: '，超出目标预算 '),
                              TextSpan(
                                text: '¥${formatYen(-balance)}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: QtColors.danger,
                                ),
                              ),
                              const TextSpan(text: '，可在行程详情中微调替换平替点位。'),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // 3. Full Trip Days Quick Jump (matching prototype .day-mini-row & .day-mini-badge 1:1)
        const Padding(
          padding: EdgeInsets.fromLTRB(2, 0, 2, 10),
          child: Text(
            '全日程速览（点击切换地图与详情）',
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              color: QtColors.inkSub,
            ),
          ),
        ),
        for (var i = 0; i < trip.days.length; i++) ...[
          if (i > 0) const SizedBox(height: 8),
          Material(
            color: QtColors.surface,
            borderRadius: BorderRadius.circular(14),
            child: InkWell(
              onTap: () => setState(() {
                _selectedDayIdx = i;
                _selectedPinIdx = 0;
              }),
              borderRadius: BorderRadius.circular(14),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: i == safeDayIdx ? QtColors.blue200 : QtColors.border,
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8.5, vertical: 3.5),
                      decoration: BoxDecoration(
                        color: QtColors.blue100,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        'D${trip.days[i].dayNum}',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: QtColors.blue700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        trip.days[i].title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: QtColors.ink,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '${trip.days[i].nodes.length} 站',
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: QtColors.inkTertiary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  List<Offset> _computePinPoints(List<TripNodeModel> nodes, Size size) {
    if (nodes.isEmpty) return const [];
    const padX = 36.0;
    const padTop = 52.0;
    const padBottom = 32.0;
    final usableW = max<double>(1, size.width - padX * 2);
    final usableH = max<double>(1, size.height - padTop - padBottom);

    final withCoords = nodes.where((n) => n.lat != null && n.lng != null).toList();
    if (withCoords.length == nodes.length && nodes.length > 1) {
      final lats = nodes.map((n) => n.lat!).toList();
      final lngs = nodes.map((n) => n.lng!).toList();
      final minLat = lats.reduce(min);
      final maxLat = lats.reduce(max);
      final minLng = lngs.reduce(min);
      final maxLng = lngs.reduce(max);
      final spanLat = max(0.002, maxLat - minLat);
      final spanLng = max(0.002, maxLng - minLng);

      final rawPoints = nodes.map((n) {
        final nx = (n.lng! - minLng) / spanLng;
        final ny = 1.0 - (n.lat! - minLat) / spanLat;
        return Offset(padX + nx * usableW, padTop + ny * usableH);
      }).toList();
      return _spreadOverlappingPoints(rawPoints, size);
    }

    // Prototype scenic pin layout when coordinates are absent (never wraps pins onto each other)
    if (nodes.length <= 5) {
      const presetRatios = <(double, double)>[
        (0.18, 0.72),
        (0.42, 0.44),
        (0.68, 0.60),
        (0.86, 0.34),
        (0.56, 0.28),
      ];
      return List<Offset>.generate(nodes.length, (i) {
        final (rx, ry) = presetRatios[i];
        return Offset(rx * size.width, ry * size.height);
      });
    }

    // Smooth non-overlapping wave layout for 6+ nodes
    return List<Offset>.generate(nodes.length, (i) {
      final t = i / (nodes.length - 1);
      final x = padX + t * usableW;
      final y = padTop + usableH * (0.52 + 0.36 * (i.isEven ? 0.85 : -0.75) * cos(t * pi * 0.6));
      return Offset(x, y.clamp(padTop, size.height - padBottom));
    });
  }

  List<Offset> _spreadOverlappingPoints(List<Offset> pts, Size size) {
    final result = List<Offset>.of(pts);
    const minDist = 30.0;
    for (var pass = 0; pass < 3; pass++) {
      for (var i = 0; i < result.length; i++) {
        for (var j = i + 1; j < result.length; j++) {
          final delta = result[j] - result[i];
          final dist = delta.distance;
          if (dist < minDist) {
            final dir = dist > 0.01 ? delta / dist : Offset(cos(j * 1.3), sin(j * 1.3));
            final push = (minDist - dist) * 0.55;
            result[i] = Offset(
              (result[i].dx - dir.dx * push).clamp(28.0, size.width - 28.0),
              (result[i].dy - dir.dy * push).clamp(48.0, size.height - 26.0),
            );
            result[j] = Offset(
              (result[j].dx + dir.dx * push).clamp(28.0, size.width - 28.0),
              (result[j].dy + dir.dy * push).clamp(48.0, size.height - 26.0),
            );
          }
        }
      }
    }
    return result;
  }
}

/// Glacier-blue schematic route map canvas matching prototype SVG map background + dashed arcs.
class _GlacierRouteMapPainter extends CustomPainter {
  const _GlacierRouteMapPainter({required this.points});

  final List<Offset> points;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;

    // 1. Glacier water gradient background
    final bgPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFFD7EFFD), Color(0xFFF2F9FF)],
      ).createShader(rect);
    canvas.drawRect(rect, bgPaint);

    // 2. Soft abstract map contours & river
    final w = size.width;
    final h = size.height;
    final contour1 = Path()
      ..moveTo(-20, h * 0.22)
      ..quadraticBezierTo(w * 0.26, h * 0.12, w * 0.53, h * 0.35)
      ..quadraticBezierTo(w * 0.80, h * 0.56, w + 20, h * 0.20);
    canvas.drawPath(
      contour1,
      Paint()
        ..color = const Color(0x94FFFFFF)
        ..strokeWidth = 14
        ..style = PaintingStyle.stroke,
    );

    final contour2 = Path()
      ..moveTo(-20, h * 0.79)
      ..quadraticBezierTo(w * 0.30, h * 0.62, w * 0.64, h * 0.77)
      ..quadraticBezierTo(w * 0.86, h * 0.86, w + 20, h * 0.65);
    canvas.drawPath(
      contour2,
      Paint()
        ..color = const Color(0x73BFE3FD)
        ..strokeWidth = 16
        ..style = PaintingStyle.stroke,
    );

    // Subtle white grid lines
    final gridPaint = Paint()
      ..color = const Color(0x73FFFFFF)
      ..strokeWidth = 1;
    for (final fx in [0.12, 0.36, 0.61, 0.86]) {
      canvas.drawLine(Offset(w * fx, 0), Offset(w * fx, h), gridPaint);
    }
    for (final fy in [0.28, 0.61]) {
      canvas.drawLine(Offset(0, h * fy), Offset(w, h * fy), gridPaint);
    }

    // 3. Dashed quadratic Bézier route arc connecting points
    if (points.length > 1) {
      final routePath = Path()..moveTo(points.first.dx, points.first.dy);
      for (var i = 1; i < points.length; i++) {
        final prev = points[i - 1];
        final curr = points[i];
        final ctrl = Offset((prev.dx + curr.dx) / 2, min(prev.dy, curr.dy) - 22);
        routePath.quadraticBezierTo(ctrl.dx, ctrl.dy, curr.dx, curr.dy);
      }

      final routePaint = Paint()
        ..color = QtColors.blue500
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke;

      const dashLen = 6.0;
      const gapLen = 5.0;
      for (final metric in routePath.computeMetrics()) {
        var dist = 0.0;
        while (dist < metric.length) {
          final next = (dist + dashLen).clamp(0.0, metric.length);
          canvas.drawPath(metric.extractPath(dist, next), routePaint);
          dist += dashLen + gapLen;
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _GlacierRouteMapPainter oldDelegate) =>
      oldDelegate.points != points;
}

/// 4-Color Donut Chart matching prototype 88×88 SVG stroke-dasharray ring.
class _BudgetDonutPainter extends CustomPainter {
  const _BudgetDonutPainter({
    required this.segments,
    required this.total,
  });

  final List<({Color color, int amount})> segments;
  final int total;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    const strokeWidth = 10.0;
    final radius = (min(size.width, size.height) - strokeWidth) / 2;
    final arcRect = Rect.fromCircle(center: center, radius: radius);

    // Track ring
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = const Color(0xFFEAF4FD)
        ..strokeWidth = strokeWidth
        ..style = PaintingStyle.stroke,
    );

    var startAngle = -pi / 2;
    for (final seg in segments) {
      final frac = total > 0 ? seg.amount / total : 0.25;
      if (frac <= 0) continue;
      final sweep = frac * 2 * pi;
      canvas.drawArc(
        arcRect,
        startAngle,
        sweep,
        false,
        Paint()
          ..color = seg.color
          ..strokeWidth = strokeWidth
          ..strokeCap = StrokeCap.round
          ..style = PaintingStyle.stroke,
      );
      startAngle += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _BudgetDonutPainter oldDelegate) =>
      oldDelegate.total != total || oldDelegate.segments != segments;
}
