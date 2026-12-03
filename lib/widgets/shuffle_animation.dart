import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../config/animation_config.dart';
import '../config/app_constants.dart';
import 'tarot_card_view.dart';

/// Animasi kocok visual 5 fase (~2,4 detik) untuk `AnimationConfig.shuffleCardsPerSide`
/// kartu per sisi (28 kartu animasi + alas tumpukan). Tidak memengaruhi urutan acak.
class ShuffleAnimation extends StatefulWidget {
  const ShuffleAnimation({
    super.key,
    required this.onComplete,
    this.backImageProvider,
    this.cardWidth = 148,
  });

  final VoidCallback onComplete;
  final ImageProvider? backImageProvider;
  final double cardWidth;

  @override
  State<ShuffleAnimation> createState() => _ShuffleAnimationState();
}

class _CardVisualJitter {
  const _CardVisualJitter({
    required this.angleRad,
    required this.dx,
    required this.dy,
  });

  final double angleRad;
  final double dx;
  final double dy;
}

class _ShuffleAnimationState extends State<ShuffleAnimation>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final ImageProvider _sharedBackProvider;
  late final List<_CardVisualJitter> _jitters;
  bool _completed = false;

  @override
  void initState() {
    super.initState();
    _sharedBackProvider =
        widget.backImageProvider ?? const AssetImage(AppConstants.cardBackAsset);
    _jitters = _generateVisualJitters(AnimationConfig.shuffleAnimatedCards);
    _controller = AnimationController(
      vsync: this,
      duration: AnimationConfig.shuffleDuration,
    );
    _controller.addStatusListener(_onStatusChanged);
    _controller.forward();
  }

  List<_CardVisualJitter> _generateVisualJitters(int count) {
    final rng = math.Random.secure();
    final maxDeg = AnimationConfig.shuffleJitterMaxDeg;
    final maxPx = AnimationConfig.shuffleJitterMaxPx;
    return List<_CardVisualJitter>.generate(count, (_) {
      final deg = (rng.nextDouble() * 2.0 - 1.0) * maxDeg;
      final dx = (rng.nextDouble() * 2.0 - 1.0) * maxPx;
      final dy = (rng.nextDouble() * 2.0 - 1.0) * maxPx;
      return _CardVisualJitter(
        angleRad: deg * math.pi / 180.0,
        dx: dx,
        dy: dy,
      );
    });
  }

  void _onStatusChanged(AnimationStatus status) {
    if (!mounted) return;
    if (status == AnimationStatus.completed && !_completed) {
      _completed = true;
      widget.onComplete();
    }
  }

  @override
  void dispose() {
    _controller.removeStatusListener(_onStatusChanged);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cardHeight = widget.cardWidth / AppConstants.cardAspectRatio;
    final cacheWidth = (widget.cardWidth * 2).round().clamp(160, 420);
    final animatedCount = AnimationConfig.shuffleAnimatedCards;
    final finalCutCount = (animatedCount / 3).round();

    return Center(
      child: SizedBox(
        width: widget.cardWidth * 3.4,
        height: cardHeight * 1.6,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            final progress = _controller.value.clamp(0.0, 1.0);
            final isFinalCutSwapped =
                progress >=
                (AnimationConfig.shufflePhaseSquareEnd +
                    (1.0 - AnimationConfig.shufflePhaseSquareEnd) * 0.5);

            // Saat fase potong akhir melewati tengah, 1/3 atas dipindah ke bawah tumpukan.
            final orderedIndices = <int>[
              for (var i = 0; i < animatedCount; i++) i,
            ];
            if (isFinalCutSwapped) {
              final cutStart = animatedCount - finalCutCount;
              final rotated = <int>[
                ...orderedIndices.sublist(cutStart),
                ...orderedIndices.sublist(0, cutStart),
              ];
              orderedIndices
                ..clear()
                ..addAll(rotated);
            }

            final masukT = AnimationConfig.curve.transform(
              (progress / AnimationConfig.shufflePhaseMasukEnd).clamp(0.0, 1.0),
            );
            final masukDrop = progress < AnimationConfig.shufflePhaseMasukEnd
                ? (1.0 - masukT) * AnimationConfig.shuffleEntryOffsetY
                : 0.0;
            final masukScale = progress < AnimationConfig.shufflePhaseMasukEnd
                ? AnimationConfig.shuffleEntryScale +
                      (1.0 - AnimationConfig.shuffleEntryScale) * masukT
                : 1.0;

            return Stack(
              alignment: Alignment.center,
              children: [
                // Alas tumpukan statis mewakili ketebalan sisa kartu di bawah.
                for (var b = 0; b < 3; b++)
                  Transform.translate(
                    offset: Offset(
                      (b - 1) * 1.5,
                      (2 - b) * 2.0 + masukDrop,
                    ),
                    child: Transform.scale(
                      scale: masukScale,
                      child: SizedBox(
                        width: widget.cardWidth,
                        child: TarotCardView(
                          isFaceUp: false,
                          backImageProvider: _sharedBackProvider,
                          backCacheWidth: cacheWidth,
                          elevation: 0.2,
                        ),
                      ),
                    ),
                  ),
                for (final index in orderedIndices)
                  _AnimatedShuffleCard(
                    index: index,
                    total: animatedCount,
                    finalCutCount: finalCutCount,
                    progress: progress,
                    cardWidth: widget.cardWidth,
                    jitter: _jitters[index],
                    backImageProvider: _sharedBackProvider,
                    backCacheWidth: cacheWidth,
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _AnimatedShuffleCard extends StatelessWidget {
  const _AnimatedShuffleCard({
    required this.index,
    required this.total,
    required this.finalCutCount,
    required this.progress,
    required this.cardWidth,
    required this.jitter,
    required this.backImageProvider,
    required this.backCacheWidth,
  });

  final int index;
  final int total;
  final int finalCutCount;
  final double progress;
  final double cardWidth;
  final _CardVisualJitter jitter;
  final ImageProvider backImageProvider;
  final int backCacheWidth;

  @override
  Widget build(BuildContext context) {
    final isRightHalf = index.isOdd;
    final halfIndex = index ~/ 2;
    final halfTotal = (total / 2).ceil();
    final spreadSide = isRightHalf ? 1.0 : -1.0;
    final cutAngleRad =
        AnimationConfig.shuffleCutAngleDeg * math.pi / 180.0;

    double dx = 0.0;
    double dy = -(index * 0.25);
    double angleRad = 0.0;
    double scale = 1.0;
    double tiltXRad = 0.0;
    double elevation = 0.25;

    if (progress < AnimationConfig.shufflePhaseMasukEnd) {
      // Fase 1: Masuk dari atas ke tengah meja sebagai satu tumpukan utuh.
      final t = AnimationConfig.curve.transform(
        (progress / AnimationConfig.shufflePhaseMasukEnd).clamp(0.0, 1.0),
      );
      dy += (1.0 - t) * AnimationConfig.shuffleEntryOffsetY;
      scale =
          AnimationConfig.shuffleEntryScale +
          (1.0 - AnimationConfig.shuffleEntryScale) * t;
      elevation = 0.85 - 0.60 * t;
    } else if (progress < AnimationConfig.shufflePhaseCutEnd) {
      // Fase 2: Potong tumpukan menjadi dua sisi dengan kemiringan berlawanan.
      final t = AnimationConfig.curve.transform(
        ((progress - AnimationConfig.shufflePhaseMasukEnd) /
                (AnimationConfig.shufflePhaseCutEnd -
                    AnimationConfig.shufflePhaseMasukEnd))
            .clamp(0.0, 1.0),
      );
      dx = spreadSide * cardWidth * AnimationConfig.shuffleCutSpreadFactor * t;
      dy = -(halfIndex * 1.1) * t;
      angleRad = spreadSide * cutAngleRad * t;
      elevation = 0.25 + 0.25 * t;
    } else if (progress < AnimationConfig.shufflePhaseRiffleEnd) {
      // Fase 3: Riffle 14 kartu per sisi bergantian dalam busur melengkung + jitter.
      final span =
          AnimationConfig.shufflePhaseRiffleEnd -
          AnimationConfig.shufflePhaseCutEnd;
      final phaseLocal = ((progress - AnimationConfig.shufflePhaseCutEnd) / span)
          .clamp(0.0, 1.0);
      const staggerBand = 0.38;
      final cardRatio = halfTotal > 1 ? halfIndex / (halfTotal - 1) : 0.0;
      final sideDelay = isRightHalf ? 0.025 : 0.0;
      final startAt = cardRatio * staggerBand + sideDelay;
      final cardT = AnimationConfig.curve.transform(
        ((phaseLocal - startAt) / (1.0 - staggerBand - 0.03)).clamp(0.0, 1.0),
      );
      final arcLift = math.sin(cardT * math.pi);
      dx =
          spreadSide *
              cardWidth *
              AnimationConfig.shuffleCutSpreadFactor *
              (1.0 - cardT) +
          jitter.dx * cardT;
      dy =
          -(halfIndex * 1.1) * (1.0 - cardT) -
          arcLift * AnimationConfig.shuffleRiffleArcHeightPx +
          jitter.dy * cardT;
      angleRad =
          spreadSide * cutAngleRad * (1.0 - cardT) + jitter.angleRad * cardT;
      tiltXRad = -arcLift * 0.22;
      elevation = 0.35 + 0.55 * arcLift;
    } else if (progress < AnimationConfig.shufflePhaseSquareEnd) {
      // Fase 4: Rapikan tumpukan ke tengah dengan squash kecil 0.98.
      final span =
          AnimationConfig.shufflePhaseSquareEnd -
          AnimationConfig.shufflePhaseRiffleEnd;
      final raw = ((progress - AnimationConfig.shufflePhaseRiffleEnd) / span)
          .clamp(0.0, 1.0);
      final t = AnimationConfig.curve.transform(raw);
      final squashWave = math.sin(raw * math.pi);
      dx = jitter.dx * (1.0 - t);
      dy = jitter.dy * (1.0 - t) - index * 0.2 * t;
      angleRad = jitter.angleRad * (1.0 - t);
      scale = 1.0 - (1.0 - AnimationConfig.shuffleSquareScale) * squashWave;
      elevation = 0.25;
    } else {
      // Fase 5: Potong akhir — sepertiga atas pindah mengitari bawah tumpukan.
      final span = 1.0 - AnimationConfig.shufflePhaseSquareEnd;
      final raw = ((progress - AnimationConfig.shufflePhaseSquareEnd) / span)
          .clamp(0.0, 1.0);
      final isCutGroup = index >= total - finalCutCount;
      final cutAngle =
          AnimationConfig.shuffleFinalCutAngleDeg * math.pi / 180.0;
      if (isCutGroup) {
        if (raw < 0.5) {
          final t = AnimationConfig.curve.transform((raw / 0.5).clamp(0.0, 1.0));
          dx = cardWidth * AnimationConfig.shuffleFinalCutSpreadFactor * t;
          dy = AnimationConfig.shuffleFinalCutLiftPx * t;
          angleRad = cutAngle * t;
          elevation = 0.25 + 0.6 * t;
        } else {
          final t = AnimationConfig.curve.transform(
            ((raw - 0.5) / 0.5).clamp(0.0, 1.0),
          );
          dx =
              cardWidth *
              AnimationConfig.shuffleFinalCutSpreadFactor *
              (1.0 - t);
          dy =
              AnimationConfig.shuffleFinalCutLiftPx * (1.0 - t) +
              math.sin(t * math.pi) * 6.0;
          angleRad = cutAngle * (1.0 - t);
          elevation = 0.25;
        }
      } else {
        // Sisa 2/3 atas bergeser halus ke posisi atas tumpukan.
        final t = AnimationConfig.curve.transform(raw);
        dy = -math.sin(t * math.pi) * 4.0;
        elevation = 0.25 + 0.15 * math.sin(t * math.pi);
      }
    }

    final matrix = Matrix4.identity()
      ..setEntry(3, 2, AnimationConfig.shufflePerspectiveDepth)
      ..rotateX(tiltXRad)
      ..rotateZ(angleRad);

    return RepaintBoundary(
      child: Transform.translate(
        offset: Offset(dx, dy),
        child: Transform.scale(
          scale: scale,
          child: Transform(
            alignment: Alignment.center,
            transform: matrix,
            child: SizedBox(
              width: cardWidth,
              child: TarotCardView(
                isFaceUp: false,
                backImageProvider: backImageProvider,
                backCacheWidth: backCacheWidth,
                elevation: elevation,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
