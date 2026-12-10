import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Custom-painted RetinAI iris/lens mark with radial medical-blue glow.
class RetinAiLogo extends StatelessWidget {
  const RetinAiLogo({
    super.key,
    this.size = 72,
    this.showWordmark = true,
  });

  final double size;
  final bool showWordmark;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: AppTheme.medicalBlue.withValues(alpha: 0.28),
                blurRadius: size * 0.65,
                spreadRadius: size * 0.1,
              ),
            ],
          ),
          child: CustomPaint(
            painter: _RetinAiMarkPainter(),
          ),
        ),
        if (showWordmark) ...[
          const SizedBox(height: 14),
          RichText(
            text: TextSpan(
              style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.6,
                  ),
              children: const [
                TextSpan(text: 'Retin'),
                TextSpan(
                  text: 'AI',
                  style: TextStyle(color: AppTheme.medicalBlue),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _RetinAiMarkPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;

    final bgPaint = Paint()
      ..color = const Color(0xFF0E1B34)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, radius, bgPaint);

    final trackPaint = Paint()
      ..color = AppTheme.navyBorder
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.045;
    canvas.drawCircle(center, radius * 0.84, trackPaint);

    final arcPaint = Paint()
      ..shader = const SweepGradient(
        colors: [
          AppTheme.medicalBlue,
          AppTheme.cyanAccent,
          AppTheme.tealAccent,
        ],
      ).createShader(Rect.fromCircle(center: center, radius: radius * 0.84))
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = size.width * 0.08;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius * 0.84),
      -math.pi * 0.72,
      math.pi * 0.68,
      false,
      arcPaint,
    );
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius * 0.84),
      math.pi * 0.25,
      math.pi * 0.62,
      false,
      arcPaint,
    );

    final innerRing = Paint()
      ..color = AppTheme.cyanAccent.withValues(alpha: 0.45)
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.045;
    canvas.drawCircle(center, radius * 0.38, innerRing);

    final pupil = Paint()
      ..color = const Color(0xFF93C5FD)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, radius * 0.16, pupil);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
