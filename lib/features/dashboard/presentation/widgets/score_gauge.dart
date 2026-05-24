import 'dart:math' as math;
import 'package:flutter/material.dart';

class ScoreGauge extends StatefulWidget {
  final double score; // Value from 0.0 to 100.0
  final double size;
  final String label;

  const ScoreGauge({
    super.key,
    required this.score,
    this.size = 220.0,
    this.label = 'Match Score',
  });

  @override
  State<ScoreGauge> createState() => _ScoreGaugeState();
}

class _ScoreGaugeState extends State<ScoreGauge>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;
  double _oldScore = 0.0;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );

    _animation = Tween<double>(
      begin: 0.0,
      end: widget.score,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));

    _controller.forward();
  }

  @override
  void didUpdateWidget(covariant ScoreGauge oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.score != widget.score) {
      _oldScore = oldWidget.score;
      _animation = Tween<double>(begin: _oldScore, end: widget.score).animate(
        CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic),
      );
      _controller.reset();
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String _getRatingText(double score) {
    if (score >= 90.0) return 'Excellent';
    if (score >= 75.0) return 'Good';
    if (score >= 50.0) return 'Average';
    return 'Needs Improvement';
  }

  Color _getRatingColor(double score) {
    if (score >= 90.0) return const Color(0xFF10B981);
    if (score >= 75.0) return Colors.indigoAccent;
    if (score >= 50.0) return Colors.amber;
    return const Color(0xFFF43F5E);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedBuilder(
          animation: _animation,
          builder: (context, child) {
            final currentScore = _animation.value;
            return SizedBox(
              width: widget.size,
              height: widget.size,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  // Custom Painter for the Gradient Gauge
                  CustomPaint(
                    size: Size(widget.size, widget.size),
                    painter: _GaugePainter(
                      progress: currentScore / 100.0,
                      trackColor: theme.brightness == Brightness.dark
                          ? Colors.grey[800]!
                          : Colors.grey[300]!,
                      glowColor: _getRatingColor(currentScore),
                    ),
                  ),

                  // Text Content inside the circle
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        currentScore.toStringAsFixed(0),
                        style: TextStyle(
                          fontSize: widget.size * 0.22,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -1.0,
                          color: theme.brightness == Brightness.dark
                              ? Colors.white
                              : Colors.grey[900],
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        widget.label.toUpperCase(),
                        style: TextStyle(
                          fontSize: widget.size * 0.045,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.5,
                          color: theme.brightness == Brightness.dark
                              ? Colors.grey[400]
                              : Colors.grey[600],
                        ),
                      ),
                      const SizedBox(height: 8),
                      // Badge
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: _getRatingColor(
                            currentScore,
                          ).withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: _getRatingColor(
                              currentScore,
                            ).withValues(alpha: 0.3),
                            width: 1,
                          ),
                        ),
                        child: Text(
                          _getRatingText(currentScore),
                          style: TextStyle(
                            fontSize: widget.size * 0.04,
                            fontWeight: FontWeight.w700,
                            color: _getRatingColor(currentScore),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }
}

class _GaugePainter extends CustomPainter {
  final double progress; // 0.0 to 1.0
  final Color trackColor;
  final Color glowColor;

  _GaugePainter({
    required this.progress,
    required this.trackColor,
    required this.glowColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final double width = size.width;
    final double height = size.height;
    final Offset center = Offset(width / 2, height / 2);
    final double strokeWidth = width * 0.08;
    final double radius = (width - strokeWidth) / 2;

    // Start angle: 135 degrees in radians
    const double startAngle = 135.0 * math.pi / 180.0;
    // Sweep angle: 270 degrees in radians
    const double totalSweepAngle = 270.0 * math.pi / 180.0;

    // 1. Draw Background Track
    final Paint trackPaint = Paint()
      ..color = trackColor
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      startAngle,
      totalSweepAngle,
      false,
      trackPaint,
    );

    if (progress <= 0.0) return;

    // 2. Draw Progress Arc with Sweep Gradient
    final double activeSweepAngle = totalSweepAngle * progress;
    final Rect arcRect = Rect.fromCircle(center: center, radius: radius);

    // Dynamic gradient based on current progress
    final Paint progressPaint = Paint()
      ..shader = const SweepGradient(
        colors: [
          Colors.indigo,
          Colors.purple,
          Colors.pinkAccent,
          Colors.orangeAccent,
        ],
        stops: [0.0, 0.35, 0.7, 1.0],
        startAngle: startAngle,
        endAngle: startAngle + totalSweepAngle,
        transform: GradientRotation(0.0),
      ).createShader(arcRect)
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(arcRect, startAngle, activeSweepAngle, false, progressPaint);

    // 3. Draw a Glowing Tip Dot Indicator
    final double currentAngle = startAngle + activeSweepAngle;
    final double indicatorX = center.dx + radius * math.cos(currentAngle);
    final double indicatorY = center.dy + radius * math.sin(currentAngle);
    final Offset indicatorOffset = Offset(indicatorX, indicatorY);

    // Glowing Blur
    final Paint glowPaint = Paint()
      ..color = glowColor.withValues(alpha: 0.5)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);
    canvas.drawCircle(indicatorOffset, strokeWidth * 0.7, glowPaint);

    // Core Indicator Dot
    final Paint corePaint = Paint()..color = Colors.white;
    canvas.drawCircle(indicatorOffset, strokeWidth * 0.35, corePaint);
  }

  @override
  bool shouldRepaint(covariant _GaugePainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.trackColor != trackColor ||
        oldDelegate.glowColor != glowColor;
  }
}
