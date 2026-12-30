import 'package:material_ui/material_ui.dart';

/// Draws the signature QingTu monoline soaring white bird ("晴羽")
/// with smooth staggered stroke-trimming via PathMetric for the first-launch splash.
class BirdStrokePainter extends CustomPainter {
  const BirdStrokePainter({
    required this.progress,
    this.color = Colors.white,
    this.strokeWidth = 4.2,
  });

  /// Animation progress from `0.0` (hidden) to `1.0` (fully drawn).
  final double progress;
  final Color color;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = (size.shortestSide / 120.0).clamp(0.1, 10.0);
    canvas
      ..save()
      ..scale(scale, scale);

    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    // Stroke 1: Head dome, delicate beak & sweeping belly-tail (0.00 -> 0.58)
    final p1 = Path()
      ..moveTo(70, 39)
      ..cubicTo(74, 31, 84, 30, 90, 37)
      ..cubicTo(92, 38.5, 94, 39.5, 96, 40)
      ..cubicTo(92, 41, 88.5, 43, 86.5, 47)
      ..cubicTo(81.5, 61, 72, 74, 54, 81)
      ..cubicTo(42, 85, 32, 85, 23, 83);

    // Stroke 2: Sweeping left wing loop (0.24 -> 0.86)
    final p2 = Path()
      ..moveTo(26, 21)
      ..cubicTo(36, 31, 52, 35, 64, 41)
      ..cubicTo(74, 47, 74, 60, 64, 64)
      ..cubicTo(48, 67, 31, 51, 26, 21)
      ..close();

    // Stroke 3: Crossing swallow tail (0.60 -> 1.00)
    final p3 = Path()
      ..moveTo(62, 50)
      ..cubicTo(57, 61, 52, 73, 46.5, 82)
      ..cubicTo(43, 88, 39, 92, 35, 95);

    _drawTrimmed(canvas, p1, paint, _segment(progress, 0, 0.58));
    _drawTrimmed(canvas, p2, paint, _segment(progress, 0.24, 0.86));
    _drawTrimmed(canvas, p3, paint, _segment(progress, 0.60, 1));

    canvas.restore();
  }

  double _segment(double t, double start, double end) {
    if (t <= start) return 0;
    if (t >= end) return 1;
    final raw = (t - start) / (end - start);
    return Curves.easeOutCubic.transform(raw);
  }

  void _drawTrimmed(Canvas canvas, Path path, Paint paint, double fraction) {
    if (fraction <= 0) return;
    if (fraction >= 1) {
      canvas.drawPath(path, paint);
      return;
    }
    for (final metric in path.computeMetrics()) {
      final extracted = metric.extractPath(0, metric.length * fraction);
      canvas.drawPath(extracted, paint);
    }
  }

  @override
  bool shouldRepaint(covariant BirdStrokePainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.color != color ||
        oldDelegate.strokeWidth != strokeWidth;
  }
}
