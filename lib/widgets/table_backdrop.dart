import 'package:material_ui/material_ui.dart';

import '../config/app_constants.dart';
import '../config/app_theme.dart';

/// Latar meja berlapis "Midnight Velvet":
/// gambar felt (`table.webp`) -> vignette gelap -> ornamen sudut emas tipis.
/// Jatuh aman ke gradasi zamrud kode jika berkas gambar hilang.
class TableBackdrop extends StatelessWidget {
  const TableBackdrop({
    super.key,
    required this.child,
    this.showCornerOrnaments = true,
    this.tableAssetPath = AppConstants.tableBackgroundAsset,
  });

  final Widget child;
  final bool showCornerOrnaments;
  final String tableAssetPath;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        // Lapis 1: gambar meja tetap (tidak ikut scroll), fallback ke gradasi zamrud.
        Positioned.fill(
          child: Image.asset(
            tableAssetPath,
            fit: BoxFit.cover,
            gaplessPlayback: true,
            errorBuilder: (context, error, stackTrace) {
              debugPrint('Table backdrop fallback ($tableAssetPath): $error');
              return const DecoratedBox(
                decoration: AppTheme.tableBackgroundDecoration,
              );
            },
          ),
        ),
        // Lapis 2: vignette tepi gelap 55% tanpa menggandakan sorotan lampu pada gambar.
        const Positioned.fill(
          child: IgnorePointer(
            child: DecoratedBox(decoration: AppTheme.vignetteDecoration),
          ),
        ),
        // Lapis 3: ornamen sudut emas tipis selaras motif punggung kartu.
        if (showCornerOrnaments)
          const Positioned.fill(
            child: IgnorePointer(
              child: RepaintBoundary(
                child: CustomPaint(painter: _TableCornerOrnamentsPainter()),
              ),
            ),
          ),
        child,
      ],
    );
  }
}

class _TableCornerOrnamentsPainter extends CustomPainter {
  const _TableCornerOrnamentsPainter();

  @override
  void paint(Canvas canvas, Size size) {
    const margin = 20.0;
    const arm = 36.0;
    const innerOffset = 7.0;

    final primaryPaint = Paint()
      ..color = AppTheme.accentMuted
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1;

    final subtlePaint = Paint()
      ..color = AppTheme.accentSubtle
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8;

    final dotPaint = Paint()
      ..color = AppTheme.accentMuted
      ..style = PaintingStyle.fill;

    void drawCorner(double cx, double cy, double sx, double sy) {
      final outer = Path()
        ..moveTo(cx, cy + sy * arm)
        ..lineTo(cx, cy)
        ..lineTo(cx + sx * arm, cy);
      canvas.drawPath(outer, primaryPaint);

      final inner = Path()
        ..moveTo(cx + sx * innerOffset, cy + sy * (arm * 0.65))
        ..lineTo(cx + sx * innerOffset, cy + sy * innerOffset)
        ..lineTo(cx + sx * (arm * 0.65), cy + sy * innerOffset);
      canvas.drawPath(inner, subtlePaint);

      canvas.drawCircle(
        Offset(cx + sx * (innerOffset + 2), cy + sy * (innerOffset + 2)),
        1.6,
        dotPaint,
      );
    }

    drawCorner(margin, margin, 1, 1);
    drawCorner(size.width - margin, margin, -1, 1);
    drawCorner(margin, size.height - margin, 1, -1);
    drawCorner(size.width - margin, size.height - margin, -1, -1);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
