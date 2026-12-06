import 'package:material_ui/material_ui.dart';

import '../config/animation_config.dart';
import '../config/app_constants.dart';
import '../config/app_theme.dart';
import 'tarot_card_view.dart';

/// Menampilkan tumpukan fisik berlapis dengan satu bayangan terpadu di bawahnya.
/// Lapisan ketebalan dilukis via `CustomPainter` agar hemat widget (bukan 78 node).
class DeckStackView extends StatelessWidget {
  const DeckStackView({
    super.key,
    required this.cardWidth,
    required this.layerCount,
    this.elevation = 0.22,
    this.backImageProvider,
    this.backCacheWidth,
    this.layerOffsetPx = AnimationConfig.shuffleStackLayerOffsetPx,
    this.interleaveOffsetsPx = const <double>[],
    this.showShadow = true,
    this.shadowMaxOpacity = AnimationConfig.shuffleShadowMaxOpacity,
  });

  final double cardWidth;
  final int layerCount;
  final double elevation;
  final ImageProvider? backImageProvider;
  final int? backCacheWidth;
  final double layerOffsetPx;
  final List<double> interleaveOffsetsPx;
  final bool showShadow;
  final double shadowMaxOpacity;

  @override
  Widget build(BuildContext context) {
    if (layerCount <= 0) {
      return const SizedBox.shrink();
    }

    final cardHeight = cardWidth / AppConstants.cardAspectRatio;
    final topIdx = layerCount - 1;
    final topDx = topIdx < interleaveOffsetsPx.length
        ? interleaveOffsetsPx[topIdx]
        : 0.0;
    final topDy = -topIdx * layerOffsetPx;

    return SizedBox(
      width: cardWidth,
      height: cardHeight,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          if (showShadow)
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(AppTheme.cardRadius),
                  boxShadow: AppTheme.cardShadowsForElevation(
                    elevation,
                    maxOpacity: shadowMaxOpacity,
                  ),
                ),
              ),
            ),
          if (layerCount > 1)
            Positioned.fill(
              child: CustomPaint(
                painter: _DeckLayersPainter(
                  layerCount: layerCount,
                  layerOffsetPx: layerOffsetPx,
                  cornerRadius: AppTheme.cardRadius,
                  strokeWidth: AnimationConfig.shuffleStackEdgeStrokePx,
                  bottomFillColor: AppTheme.deckEdgeBottomFill,
                  topFillColor: AppTheme.deckEdgeTopFill,
                  edgeColor: AppTheme.deckEdgeLine,
                  edgeLineStep: AnimationConfig.shuffleStackEdgeLineStep,
                  interleaveOffsetsPx: interleaveOffsetsPx,
                ),
              ),
            ),
          Transform.translate(
            offset: Offset(topDx, topDy),
            child: SizedBox(
              width: cardWidth,
              child: TarotCardView(
                isFaceUp: false,
                showShadow: false,
                backImageProvider: backImageProvider,
                backCacheWidth: backCacheWidth,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DeckLayersPainter extends CustomPainter {
  const _DeckLayersPainter({
    required this.layerCount,
    required this.layerOffsetPx,
    required this.cornerRadius,
    required this.strokeWidth,
    required this.bottomFillColor,
    required this.topFillColor,
    required this.edgeColor,
    required this.edgeLineStep,
    required this.interleaveOffsetsPx,
  });

  final int layerCount;
  final double layerOffsetPx;
  final double cornerRadius;
  final double strokeWidth;
  final Color bottomFillColor;
  final Color topFillColor;
  final Color edgeColor;
  final int edgeLineStep;
  final List<double> interleaveOffsetsPx;

  @override
  void paint(Canvas canvas, Size size) {
    final fillPaint = Paint()..style = PaintingStyle.fill;
    final edgePaint = Paint()
      ..color = edgeColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    final radius = Radius.circular(cornerRadius);

    // Gambar lapisan bawah ke atas (lapisan bawah sedikit lebih gelap).
    for (var i = 0; i < layerCount - 1; i++) {
      final ratio = layerCount > 2 ? i / (layerCount - 2) : 1.0;
      fillPaint.color = Color.lerp(bottomFillColor, topFillColor, ratio)!;
      final dx = i < interleaveOffsetsPx.length ? interleaveOffsetsPx[i] : 0.0;
      final dy = -i * layerOffsetPx;
      final rrect = RRect.fromRectAndRadius(
        Rect.fromLTWH(dx, dy, size.width, size.height),
        radius,
      );
      canvas.drawRRect(rrect, fillPaint);
      if (edgeLineStep > 0 && i % edgeLineStep == 0) {
        canvas.drawRRect(rrect, edgePaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DeckLayersPainter oldDelegate) {
    if (oldDelegate.layerCount != layerCount ||
        oldDelegate.layerOffsetPx != layerOffsetPx ||
        oldDelegate.cornerRadius != cornerRadius ||
        oldDelegate.strokeWidth != strokeWidth ||
        oldDelegate.bottomFillColor != bottomFillColor ||
        oldDelegate.topFillColor != topFillColor ||
        oldDelegate.edgeColor != edgeColor ||
        oldDelegate.edgeLineStep != edgeLineStep ||
        oldDelegate.interleaveOffsetsPx.length != interleaveOffsetsPx.length) {
      return true;
    }
    for (var i = 0; i < interleaveOffsetsPx.length; i++) {
      if (oldDelegate.interleaveOffsetsPx[i] != interleaveOffsetsPx[i]) {
        return true;
      }
    }
    return false;
  }
}
