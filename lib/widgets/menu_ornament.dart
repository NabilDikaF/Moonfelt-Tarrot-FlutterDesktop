import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../config/animation_config.dart';
import '../config/app_theme.dart';

/// Ornamen selestial emas di sisi kanan menu utama, selaras motif punggung kartu:
/// lingkaran konsentris, sinar berputar ~90 detik, fase bulan, dan bintang berkedip.
class MenuOrnament extends StatefulWidget {
  const MenuOrnament({
    super.key,
    required this.size,
  });

  final double size;

  @override
  State<MenuOrnament> createState() => _MenuOrnamentState();
}

class _MenuOrnamentState extends State<MenuOrnament>
    with TickerProviderStateMixin {
  late final AnimationController _rotationController;
  late final AnimationController _twinkleController;

  @override
  void initState() {
    super.initState();
    _rotationController = AnimationController(
      vsync: this,
      duration: AnimationConfig.ornamentRotationDuration,
    )..repeat();
    _twinkleController = AnimationController(
      vsync: this,
      duration: AnimationConfig.starTwinkleDuration,
    )..repeat();
  }

  @override
  void dispose() {
    _rotationController.dispose();
    _twinkleController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: SizedBox(
        width: widget.size,
        height: widget.size,
        child: AnimatedBuilder(
          animation: Listenable.merge([
            _rotationController,
            _twinkleController,
          ]),
          builder: (context, _) {
            return CustomPaint(
              painter: _MenuOrnamentPainter(
                rotationTurns: _rotationController.value,
                twinklePhase: _twinkleController.value,
              ),
            );
          },
        ),
      ),
    );
  }
}

class _MenuOrnamentPainter extends CustomPainter {
  const _MenuOrnamentPainter({
    required this.rotationTurns,
    required this.twinklePhase,
  });

  final double rotationTurns;
  final double twinklePhase;

  static const _starSpecs = <({double angleDeg, double radiusRatio, double size, double phaseOffset})>[
    (angleDeg: 22, radiusRatio: 0.78, size: 5.5, phaseOffset: 0.0),
    (angleDeg: 68, radiusRatio: 0.64, size: 4.0, phaseOffset: 0.21),
    (angleDeg: 118, radiusRatio: 0.84, size: 6.0, phaseOffset: 0.43),
    (angleDeg: 158, radiusRatio: 0.62, size: 4.5, phaseOffset: 0.67),
    (angleDeg: 204, radiusRatio: 0.80, size: 5.0, phaseOffset: 0.14),
    (angleDeg: 248, radiusRatio: 0.66, size: 3.8, phaseOffset: 0.52),
    (angleDeg: 292, radiusRatio: 0.82, size: 5.5, phaseOffset: 0.78),
    (angleDeg: 334, radiusRatio: 0.60, size: 4.2, phaseOffset: 0.35),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) * 0.46;

    // Pendaran latar halus agar ornamen menyatu dengan kain felt meja.
    final glowPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          AppTheme.accentSubtle,
          AppTheme.accentTransparent,
        ],
      ).createShader(Rect.fromCircle(center: center, radius: radius));
    canvas.drawCircle(center, radius, glowPaint);

    // Sinar berputar sangat pelan (satu putaran ~90 detik).
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(rotationTurns * math.pi * 2);

    final rayPaint = Paint()
      ..color = AppTheme.ornamentSecondary
      ..strokeWidth = 1.15;
    const rayCount = 24;
    for (var i = 0; i < rayCount; i++) {
      final angle = (i / rayCount) * math.pi * 2;
      final inner = i.isEven ? radius * 0.24 : radius * 0.36;
      final outer = i.isEven ? radius * 0.94 : radius * 0.78;
      canvas.drawLine(
        Offset(math.cos(angle) * inner, math.sin(angle) * inner),
        Offset(math.cos(angle) * outer, math.sin(angle) * outer),
        rayPaint,
      );
    }
    canvas.restore();

    // Lingkaran konsentris tipis.
    final outerRing = Paint()
      ..color = AppTheme.ornamentPrimary
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final innerRing = Paint()
      ..color = AppTheme.ornamentSecondary
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.15;
    canvas.drawCircle(center, radius * 0.92, outerRing);
    canvas.drawCircle(center, radius * 0.70, innerRing);
    canvas.drawCircle(center, radius * 0.42, outerRing);

    // Bintang 8-sudut di pusat motif.
    _drawEightPointStar(
      canvas,
      center,
      outerRadius: radius * 0.24,
      innerRadius: radius * 0.08,
      paint: outerRing,
    );

    // Empat fase bulan simetris pada sumbu utama.
    _drawMoonPhase(
      canvas,
      Offset(center.dx, center.dy - radius * 0.70),
      radius * 0.065,
      crescentShift: 0.0,
    );
    _drawMoonPhase(
      canvas,
      Offset(center.dx, center.dy + radius * 0.70),
      radius * 0.065,
      crescentShift: 0.0,
    );
    _drawMoonPhase(
      canvas,
      Offset(center.dx - radius * 0.70, center.dy),
      radius * 0.065,
      crescentShift: radius * 0.045,
    );
    _drawMoonPhase(
      canvas,
      Offset(center.dx + radius * 0.70, center.dy),
      radius * 0.065,
      crescentShift: -radius * 0.045,
    );

    // Bintang-bintang kecil berkedip halus.
    for (final spec in _starSpecs) {
      final rad = spec.angleDeg * math.pi / 180.0;
      final pos = Offset(
        center.dx + math.cos(rad) * radius * spec.radiusRatio,
        center.dy + math.sin(rad) * radius * spec.radiusRatio,
      );
      final wave = 0.5 + 0.5 * math.sin((twinklePhase + spec.phaseOffset) * math.pi * 2);
      final alpha = 0.22 + 0.65 * wave;
      final starPaint = Paint()
        ..color = AppTheme.accent.withValues(alpha: alpha)
        ..style = PaintingStyle.fill;
      _drawFourPointStar(canvas, pos, spec.size * (0.85 + 0.2 * wave), starPaint);
    }
  }

  void _drawMoonPhase(
    Canvas canvas,
    Offset pos,
    double r, {
    required double crescentShift,
  }) {
    final fillPaint = Paint()
      ..color = AppTheme.accentMuted
      ..style = PaintingStyle.fill;
    final strokePaint = Paint()
      ..color = AppTheme.accent
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    if (crescentShift == 0.0) {
      canvas.drawCircle(pos, r, strokePaint);
      canvas.drawCircle(pos, r * 0.55, fillPaint);
      return;
    }

    final full = Path()..addOval(Rect.fromCircle(center: pos, radius: r));
    final cut = Path()
      ..addOval(
        Rect.fromCircle(
          center: Offset(pos.dx + crescentShift, pos.dy),
          radius: r * 0.88,
        ),
      );
    final crescent = Path.combine(PathOperation.difference, full, cut);
    canvas.drawPath(crescent, fillPaint);
    canvas.drawPath(crescent, strokePaint);
  }

  void _drawFourPointStar(
    Canvas canvas,
    Offset center,
    double r,
    Paint paint,
  ) {
    final inner = r * 0.28;
    final path = Path()
      ..moveTo(center.dx, center.dy - r)
      ..lineTo(center.dx + inner, center.dy - inner)
      ..lineTo(center.dx + r, center.dy)
      ..lineTo(center.dx + inner, center.dy + inner)
      ..lineTo(center.dx, center.dy + r)
      ..lineTo(center.dx - inner, center.dy + inner)
      ..lineTo(center.dx - r, center.dy)
      ..lineTo(center.dx - inner, center.dy - inner)
      ..close();
    canvas.drawPath(path, paint);
  }

  void _drawEightPointStar(
    Canvas canvas,
    Offset center, {
    required double outerRadius,
    required double innerRadius,
    required Paint paint,
  }) {
    final path = Path();
    const points = 16;
    for (var i = 0; i < points; i++) {
      final r = i.isEven ? outerRadius : innerRadius;
      final angle = (i / points) * math.pi * 2 - math.pi / 2;
      final pt = Offset(
        center.dx + math.cos(angle) * r,
        center.dy + math.sin(angle) * r,
      );
      if (i == 0) {
        path.moveTo(pt.dx, pt.dy);
      } else {
        path.lineTo(pt.dx, pt.dy);
      }
    }
    path.close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _MenuOrnamentPainter oldDelegate) =>
      oldDelegate.rotationTurns != rotationTurns ||
      oldDelegate.twinklePhase != twinklePhase;
}
