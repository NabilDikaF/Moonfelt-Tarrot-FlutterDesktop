import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../config/animation_config.dart';
import '../config/app_constants.dart';
import 'tarot_card_view.dart';

/// Animasi kocok visual (riffle) untuk `AnimationConfig.shuffleAnimatedCards`
/// kartu teratas. Tidak mengetahui atau memengaruhi hasil urutan acak.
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

class _ShuffleAnimationState extends State<ShuffleAnimation>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final ImageProvider _sharedBackProvider;
  bool _completed = false;

  @override
  void initState() {
    super.initState();
    _sharedBackProvider =
        widget.backImageProvider ?? const AssetImage(AppConstants.cardBackAsset);
    _controller = AnimationController(
      vsync: this,
      duration: AnimationConfig.shuffleDuration,
    );
    _controller.addStatusListener(_onStatusChanged);
    _controller.forward();
  }

  void _onStatusChanged(AnimationStatus status) {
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

    return Center(
      child: SizedBox(
        width: widget.cardWidth * 3.2,
        height: cardHeight * 1.5,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            // Dua siklus riffle berurutan dalam satu durasi total agar terasa seperti kocokan nyata.
            final raw = _controller.value;
            final cycleProgress = (raw * 2.0) % 1.0;
            final isFinalSettle = raw >= 0.999;

            return Stack(
              alignment: Alignment.center,
              children: [
                // Alas tumpukan statis mewakili sisa kartu di bawah.
                for (var b = 0; b < 3; b++)
                  Transform.translate(
                    offset: Offset((b - 1) * 1.5, (2 - b) * 2.0),
                    child: SizedBox(
                      width: widget.cardWidth,
                      child: TarotCardView(
                        isFaceUp: false,
                        backImageProvider: _sharedBackProvider,
                        backCacheWidth: cacheWidth,
                      ),
                    ),
                  ),
                for (var i = 0; i < animatedCount; i++)
                  _AnimatedShuffleCard(
                    index: i,
                    total: animatedCount,
                    cycleProgress: isFinalSettle ? 1.0 : cycleProgress,
                    cardWidth: widget.cardWidth,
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
    required this.cycleProgress,
    required this.cardWidth,
    required this.backImageProvider,
    required this.backCacheWidth,
  });

  final int index;
  final int total;
  final double cycleProgress;
  final double cardWidth;
  final ImageProvider backImageProvider;
  final int backCacheWidth;

  @override
  Widget build(BuildContext context) {
    final isRightHalf = index.isOdd;
    final halfIndex = index ~/ 2;
    final halfTotal = (total / 2).ceil();
    final spreadSide = isRightHalf ? 1.0 : -1.0;

    // Fase 0..0.38: belah ke kiri/kanan; 0.38..0.82: jalin kembali; 0.82..1.0: rapikan tumpukan.
    final double dx;
    final double dy;
    final double angleRad;

    if (cycleProgress < 0.38) {
      final t = AnimationConfig.curve.transform(
        (cycleProgress / 0.38).clamp(0.0, 1.0),
      );
      dx = spreadSide * cardWidth * 0.72 * t;
      dy = -halfIndex * 1.5 * t;
      angleRad = spreadSide * 0.14 * t;
    } else if (cycleProgress < 0.82) {
      final stagger = (halfIndex / math.max(1, halfTotal - 1)) * 0.32;
      final local =
          (((cycleProgress - 0.38) / 0.44) - stagger) / (1.0 - stagger);
      final t = AnimationConfig.curve.transform(local.clamp(0.0, 1.0));
      dx = spreadSide * cardWidth * 0.72 * (1.0 - t);
      dy = -math.sin(t * math.pi) * 22.0 - (index * 0.6 * t);
      angleRad = spreadSide * 0.14 * (1.0 - t);
    } else {
      final t = AnimationConfig.curve.transform(
        ((cycleProgress - 0.82) / 0.18).clamp(0.0, 1.0),
      );
      dx = 0.0;
      dy = -index * 0.5 * (1.0 - t);
      angleRad = 0.0;
    }

    return RepaintBoundary(
      child: Transform.translate(
        offset: Offset(dx, dy),
        child: Transform.rotate(
          angle: angleRad,
          child: SizedBox(
            width: cardWidth,
            child: TarotCardView(
              isFaceUp: false,
              backImageProvider: backImageProvider,
              backCacheWidth: backCacheWidth,
            ),
          ),
        ),
      ),
    );
  }
}
