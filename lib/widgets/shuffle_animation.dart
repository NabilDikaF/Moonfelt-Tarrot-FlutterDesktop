import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:material_ui/material_ui.dart';

import '../config/animation_config.dart';
import '../config/app_constants.dart';
import 'deck_stack_view.dart';
import 'tarot_card_view.dart';

/// Identifikasi tiap fase dalam animasi kocok visual beserta transisi keluarnya.
enum ShufflePhaseId { entry, cut, riffle, square, finalCut, exit }

/// Rentang waktu (milidetik) satu fase animasi kocok.
class ShufflePhaseWindow {
  const ShufflePhaseWindow({
    required this.phase,
    required this.startMs,
    required this.endMs,
  });

  final ShufflePhaseId phase;
  final int startMs;
  final int endMs;
}

/// Menghasilkan jadwal fase kocok hingga fase keluar (tanpa celah diam > 100 ms).
List<ShufflePhaseWindow> buildShufflePhaseWindows() {
  const t0 = 0;
  const t1 = t0 + AnimationConfig.shuffleEntryDurationMs;
  const t2 = t1 + AnimationConfig.shuffleCutDurationMs;
  const t3 = t2 + AnimationConfig.shuffleRiffleDurationMs;
  const t4 = t3 + AnimationConfig.shuffleSquareDurationMs;
  const finalCutStart = t4 - AnimationConfig.shuffleSquareFinalCutOverlapMs;
  const t5 = finalCutStart + AnimationConfig.shuffleFinalCutDurationMs;
  const exitStart = t5 - AnimationConfig.shuffleExitOverlapMs;
  const exitEnd = exitStart + AnimationConfig.dealDeckSlideDurationMs;
  return const [
    ShufflePhaseWindow(phase: ShufflePhaseId.entry, startMs: t0, endMs: t1),
    ShufflePhaseWindow(phase: ShufflePhaseId.cut, startMs: t1, endMs: t2),
    ShufflePhaseWindow(phase: ShufflePhaseId.riffle, startMs: t2, endMs: t3),
    ShufflePhaseWindow(phase: ShufflePhaseId.square, startMs: t3, endMs: t4),
    ShufflePhaseWindow(
      phase: ShufflePhaseId.finalCut,
      startMs: finalCutStart,
      endMs: t5,
    ),
    ShufflePhaseWindow(
      phase: ShufflePhaseId.exit,
      startMs: exitStart,
      endMs: exitEnd,
    ),
  ];
}

/// Jumlah lapisan pada belahan kiri, kanan, tengah, serta kartu terbang serentak saat riffle.
class ShuffleRiffleCounts {
  const ShuffleRiffleCounts({
    required this.leftLayers,
    required this.rightLayers,
    required this.centerLayers,
    required this.leftLaunched,
    required this.rightLaunched,
    required this.leftLanded,
    required this.rightLanded,
    required this.airborneCount,
  });

  final int leftLayers;
  final int rightLayers;
  final int centerLayers;
  final int leftLaunched;
  final int rightLaunched;
  final int leftLanded;
  final int rightLanded;
  final int airborneCount;
}

/// Menghitung ketebalan visual belahan kiri, kanan, tengah, dan kartu yang sedang terbang.
ShuffleRiffleCounts computeShuffleRiffleCounts(double riffleElapsedMs) {
  const perSide = AnimationConfig.shuffleCardsPerSide;
  const totalAnimated = AnimationConfig.shuffleAnimatedCards;
  const stepMs = AnimationConfig.shuffleRiffleStepMs;
  const flightMs = AnimationConfig.shuffleRiffleCardFlightMs;
  const totalLayers = AnimationConfig.shuffleStackLayers;
  final halfMax = (totalLayers / 2).ceil();

  var leftLaunched = 0;
  var rightLaunched = 0;
  var leftLanded = 0;
  var rightLanded = 0;
  var airborneCount = 0;

  for (var step = 0; step < totalAnimated; step++) {
    final start = step * stepMs;
    final end = start + flightMs;
    final isRight = step.isOdd;
    if (riffleElapsedMs >= start) {
      if (isRight) {
        rightLaunched++;
      } else {
        leftLaunched++;
      }
    }
    if (riffleElapsedMs >= end) {
      if (isRight) {
        rightLanded++;
      } else {
        leftLanded++;
      }
    }
    if (riffleElapsedMs >= start && riffleElapsedMs < end) {
      airborneCount++;
    }
  }

  final leftLayers = ((perSide - leftLaunched) / perSide * halfMax)
      .ceil()
      .clamp(0, halfMax);
  final rightLayers = ((perSide - rightLaunched) / perSide * halfMax)
      .ceil()
      .clamp(0, halfMax);
  final landedTotal = leftLanded + rightLanded;
  final centerLayers = landedTotal >= totalAnimated
      ? totalLayers
      : (landedTotal / totalAnimated * totalLayers).round().clamp(
          0,
          totalLayers,
        );

  return ShuffleRiffleCounts(
    leftLayers: leftLayers,
    rightLayers: rightLayers,
    centerLayers: centerLayers,
    leftLaunched: leftLaunched,
    rightLaunched: rightLaunched,
    leftLanded: leftLanded,
    rightLanded: rightLanded,
    airborneCount: airborneCount,
  );
}

/// Animasi kocok visual 5 fase (~2,4 detik) dengan tumpukan berlapis indigo gelap,
/// satu bayangan lembut, riffle rapi (<= 4 kartu serentak), rapikan 120 ms, dan
/// potong akhir blok 1/3 tebal yang tumpang tindih 100 ms tanpa jeda diam.
/// Hanya bersifat visual; tidak memengaruhi urutan atau hasil acak.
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

class _FlyingRiffleCard {
  const _FlyingRiffleCard({
    required this.slotIndex,
    required this.isRightHalf,
    required this.startMs,
    required this.cardT,
  });

  final int slotIndex;
  final bool isRightHalf;
  final int startMs;
  final double cardT;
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
    final maxDeg = math.min(
      AnimationConfig.shuffleJitterMaxDeg,
      AnimationConfig.shuffleRiffleMaxCardRotDeg,
    );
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

    return Center(
      child: SizedBox(
        width: widget.cardWidth * 3.4,
        height: cardHeight * 1.6,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            final elapsedMs =
                _controller.value.clamp(0.0, 1.0) *
                AnimationConfig.shuffleDurationMs;
            return Stack(
              alignment: Alignment.center,
              clipBehavior: Clip.none,
              children: _buildFrameChildren(
                elapsedMs: elapsedMs,
                cacheWidth: cacheWidth,
              ),
            );
          },
        ),
      ),
    );
  }

  List<Widget> _buildFrameChildren({
    required double elapsedMs,
    required int cacheWidth,
  }) {
    const entryEnd = AnimationConfig.shuffleEntryDurationMs;
    const cutEnd = entryEnd + AnimationConfig.shuffleCutDurationMs;
    const riffleEnd = cutEnd + AnimationConfig.shuffleRiffleDurationMs;
    const squareEnd = riffleEnd + AnimationConfig.shuffleSquareDurationMs;
    const finalCutStart =
        squareEnd - AnimationConfig.shuffleSquareFinalCutOverlapMs;

    if (elapsedMs < entryEnd) {
      return _buildEntryPhase(elapsedMs: elapsedMs, cacheWidth: cacheWidth);
    }
    if (elapsedMs < cutEnd) {
      return _buildCutPhase(
        localMs: elapsedMs - entryEnd,
        cacheWidth: cacheWidth,
      );
    }
    if (elapsedMs < riffleEnd) {
      return _buildRifflePhase(
        localMs: elapsedMs - cutEnd,
        cacheWidth: cacheWidth,
      );
    }
    if (elapsedMs < finalCutStart) {
      return _buildSquarePhase(
        localMs: elapsedMs - riffleEnd,
        cacheWidth: cacheWidth,
      );
    }
    final squareProgress =
        ((elapsedMs - riffleEnd) / AnimationConfig.shuffleSquareDurationMs)
            .clamp(0.0, 1.0);
    return _buildFinalCutPhase(
      localMs: elapsedMs - finalCutStart,
      squareProgress: squareProgress,
      cacheWidth: cacheWidth,
    );
  }

  List<Widget> _buildEntryPhase({
    required double elapsedMs,
    required int cacheWidth,
  }) {
    final raw = (elapsedMs / AnimationConfig.shuffleEntryDurationMs).clamp(
      0.0,
      1.0,
    );
    final t = AnimationConfig.curve.transform(raw);
    final dy = (1.0 - t) * AnimationConfig.shuffleEntryOffsetY;
    final scale = lerpDouble(AnimationConfig.shuffleEntryScale, 1.0, t)!;
    final elevation = lerpDouble(0.72, 0.20, t)!;

    return [
      Transform.translate(
        offset: Offset(0, dy),
        child: Transform.scale(
          scale: scale,
          child: DeckStackView(
            cardWidth: widget.cardWidth,
            layerCount: AnimationConfig.shuffleStackLayers,
            elevation: elevation,
            backImageProvider: _sharedBackProvider,
            backCacheWidth: cacheWidth,
          ),
        ),
      ),
    ];
  }

  List<Widget> _buildCutPhase({
    required double localMs,
    required int cacheWidth,
  }) {
    final raw = (localMs / AnimationConfig.shuffleCutDurationMs).clamp(
      0.0,
      1.0,
    );
    final t = AnimationConfig.curve.transform(raw);
    const totalLayers = AnimationConfig.shuffleStackLayers;
    const leftLayers = totalLayers ~/ 2;
    const rightLayers = totalLayers - leftLayers;
    final spreadX =
        widget.cardWidth * AnimationConfig.shuffleCutSpreadFactor * t;
    final cutAngleRad = AnimationConfig.shuffleCutAngleDeg * math.pi / 180.0;
    const rightStartY = -(leftLayers * AnimationConfig.shuffleStackLayerOffsetPx);
    final rightDy = lerpDouble(rightStartY, 0.0, t)!;
    final elevation = lerpDouble(0.20, 0.28, t)!;

    return [
      _transformedStack(
        dx: -spreadX,
        dy: 0.0,
        angleRad: cutAngleRad * t,
        child: DeckStackView(
          cardWidth: widget.cardWidth,
          layerCount: leftLayers,
          elevation: elevation,
          backImageProvider: _sharedBackProvider,
          backCacheWidth: cacheWidth,
        ),
      ),
      _transformedStack(
        dx: spreadX,
        dy: rightDy,
        angleRad: -cutAngleRad * t,
        child: DeckStackView(
          cardWidth: widget.cardWidth,
          layerCount: rightLayers,
          elevation: elevation,
          // Bayangan belahan atas memudar masuk saat mulai terpisah dari belahan bawah.
          shadowMaxOpacity: AnimationConfig.shuffleShadowMaxOpacity * t,
          backImageProvider: _sharedBackProvider,
          backCacheWidth: cacheWidth,
        ),
      ),
    ];
  }

  List<Widget> _buildRifflePhase({
    required double localMs,
    required int cacheWidth,
  }) {
    final counts = computeShuffleRiffleCounts(localMs);
    final spreadX = widget.cardWidth * AnimationConfig.shuffleCutSpreadFactor;
    final cutAngleRad = AnimationConfig.shuffleCutAngleDeg * math.pi / 180.0;

    final centerInterleave = <double>[
      for (var i = 0; i < counts.centerLayers; i++)
        (i.isEven ? -1.0 : 1.0) *
            AnimationConfig.shuffleRiffleInterleaveOffsetPx,
    ];

    const totalAnimated = AnimationConfig.shuffleAnimatedCards;
    const stepMs = AnimationConfig.shuffleRiffleStepMs;
    const flightMs = AnimationConfig.shuffleRiffleCardFlightMs;

    final flying = <_FlyingRiffleCard>[];
    for (var step = 0; step < totalAnimated; step++) {
      final start = step * stepMs;
      if (localMs >= start && localMs < start + flightMs) {
        flying.add(
          _FlyingRiffleCard(
            slotIndex: step,
            isRightHalf: step.isOdd,
            startMs: start,
            cardT: AnimationConfig.curve.transform(
              ((localMs - start) / flightMs).clamp(0.0, 1.0),
            ),
          ),
        );
      }
    }

    return [
      if (counts.centerLayers > 0)
        DeckStackView(
          cardWidth: widget.cardWidth,
          layerCount: counts.centerLayers,
          elevation: 0.22,
          interleaveOffsetsPx: centerInterleave,
          backImageProvider: _sharedBackProvider,
          backCacheWidth: cacheWidth,
        ),
      if (counts.leftLayers > 0)
        _transformedStack(
          dx: -spreadX,
          dy: 0.0,
          angleRad: cutAngleRad,
          child: DeckStackView(
            cardWidth: widget.cardWidth,
            layerCount: counts.leftLayers,
            elevation: 0.25,
            backImageProvider: _sharedBackProvider,
            backCacheWidth: cacheWidth,
          ),
        ),
      if (counts.rightLayers > 0)
        _transformedStack(
          dx: spreadX,
          dy: 0.0,
          angleRad: -cutAngleRad,
          child: DeckStackView(
            cardWidth: widget.cardWidth,
            layerCount: counts.rightLayers,
            elevation: 0.25,
            backImageProvider: _sharedBackProvider,
            backCacheWidth: cacheWidth,
          ),
        ),
      for (final card in flying)
        _buildFlyingRiffleCard(
          card: card,
          spreadX: spreadX,
          originLayers: math.max(
            1,
            card.isRightHalf ? counts.rightLayers : counts.leftLayers,
          ),
          centerLayers: counts.centerLayers,
          cacheWidth: cacheWidth,
        ),
    ];
  }

  Widget _buildFlyingRiffleCard({
    required _FlyingRiffleCard card,
    required double spreadX,
    required int originLayers,
    required int centerLayers,
    required int cacheWidth,
  }) {
    final spreadSide = card.isRightHalf ? 1.0 : -1.0;
    final t = card.cardT;
    final arc = math.sin(t * math.pi);
    final jitter = _jitters[card.slotIndex];

    // Lepas dari sudut dalam belahan, mendarat tegak lurus di satu sumbu x tengah.
    final startX = spreadSide * (spreadX - widget.cardWidth * 0.08);
    final startY = -(originLayers * AnimationConfig.shuffleStackLayerOffsetPx);
    final endY = -(centerLayers * AnimationConfig.shuffleStackLayerOffsetPx);

    final dx = lerpDouble(startX, 0.0, t)! + jitter.dx * arc;
    final dy =
        lerpDouble(startY, endY, t)! -
        arc * AnimationConfig.shuffleRiffleArcHeightPx +
        jitter.dy * arc;
    final maxRotRad =
        AnimationConfig.shuffleRiffleMaxCardRotDeg * math.pi / 180.0;
    final angleRad = (jitter.angleRad * arc).clamp(-maxRotRad, maxRotRad);
    final tiltXRad = -arc * 0.12;

    final matrix = Matrix4.identity()
      ..setEntry(3, 2, AnimationConfig.shufflePerspectiveDepth)
      ..rotateX(tiltXRad)
      ..rotateZ(angleRad);

    return RepaintBoundary(
      child: Transform.translate(
        offset: Offset(dx, dy),
        child: Transform(
          alignment: Alignment.center,
          transform: matrix,
          child: SizedBox(
            width: widget.cardWidth,
            child: TarotCardView(
              isFaceUp: false,
              backImageProvider: _sharedBackProvider,
              backCacheWidth: cacheWidth,
              elevation: arc * 0.40,
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _buildSquarePhase({
    required double localMs,
    required int cacheWidth,
  }) {
    final raw = (localMs / AnimationConfig.shuffleSquareDurationMs).clamp(
      0.0,
      1.0,
    );
    final t = AnimationConfig.curve.transform(raw);
    final squashWave = math.sin(raw * math.pi);
    final scale =
        1.0 - (1.0 - AnimationConfig.shuffleSquareScale) * squashWave;
    final elevation = 0.22 - 0.12 * squashWave;

    final interleave = <double>[
      for (var i = 0; i < AnimationConfig.shuffleStackLayers; i++)
        (i.isEven ? -1.0 : 1.0) *
            AnimationConfig.shuffleRiffleInterleaveOffsetPx *
            (1.0 - t),
    ];

    return [
      Transform.scale(
        scale: scale,
        child: DeckStackView(
          cardWidth: widget.cardWidth,
          layerCount: AnimationConfig.shuffleStackLayers,
          elevation: elevation,
          interleaveOffsetsPx: interleave,
          backImageProvider: _sharedBackProvider,
          backCacheWidth: cacheWidth,
        ),
      ),
    ];
  }

  List<Widget> _buildFinalCutPhase({
    required double localMs,
    required double squareProgress,
    required int cacheWidth,
  }) {
    const totalMs = AnimationConfig.shuffleFinalCutDurationMs;
    const holdMs = AnimationConfig.shuffleFinalCutHoldMs;
    const liftMs = 80.0;
    const slideOutEndMs = 150.0;
    const holdEndMs = slideOutEndMs + holdMs; // 230 ms
    const tuckEndMs = totalMs - AnimationConfig.shuffleExitOverlapMs; // 450 ms

    const totalLayers = AnimationConfig.shuffleStackLayers;
    final cutLayers = (totalLayers * AnimationConfig.shuffleFinalCutFraction)
        .round()
        .clamp(1, totalLayers - 1);
    final baseLayers = totalLayers - cutLayers;

    final squareRemain =
        1.0 - AnimationConfig.curve.transform(squareProgress.clamp(0.0, 1.0));
    final squareScale = squareProgress < 1.0
        ? 1.0 -
              (1.0 - AnimationConfig.shuffleSquareScale) *
                  math.sin(squareProgress * math.pi)
        : 1.0;

    if (localMs >= tuckEndMs) {
      final bRaw = ((localMs - tuckEndMs) / (totalMs - tuckEndMs)).clamp(
        0.0,
        1.0,
      );
      final wave = math.sin(bRaw * math.pi);
      return [
        Transform.translate(
          offset: Offset(0, wave * AnimationConfig.shuffleFinalCutBouncePx),
          child: Transform.scale(
            scale: 1.0 - 0.015 * wave,
            child: DeckStackView(
              cardWidth: widget.cardWidth,
              layerCount: totalLayers,
              elevation: 0.22 - 0.06 * wave,
              backImageProvider: _sharedBackProvider,
              backCacheWidth: cacheWidth,
            ),
          ),
        ),
      ];
    }

    const offsetPx = AnimationConfig.shuffleStackLayerOffsetPx;
    final cutStartY = -(baseLayers * offsetPx);
    final cutLiftedY = cutStartY + AnimationConfig.shuffleFinalCutLiftPx;
    final cutSpreadX =
        widget.cardWidth * AnimationConfig.shuffleFinalCutSpreadFactor;
    final baseShiftX =
        -widget.cardWidth * AnimationConfig.shuffleFinalCutBaseShiftFactor;
    final cutAngleRad =
        AnimationConfig.shuffleFinalCutAngleDeg * math.pi / 180.0;

    double cutDx = 0.0;
    double cutDy = cutStartY;
    double cutAngle = 0.0;
    double cutElevation = 0.22;
    double cutShadowOpacity = AnimationConfig.shuffleShadowMaxOpacity;

    double baseDx = 0.0;
    double baseDy = 0.0;
    double baseElevation = 0.20;
    double baseShadowOpacity = AnimationConfig.shuffleShadowMaxOpacity;

    if (localMs < slideOutEndMs) {
      // Angkat dan geser ke samping dimulai serentak sejak awal agar tanpa jeda diam.
      final liftT = AnimationConfig.curve.transform(
        (localMs / liftMs).clamp(0.0, 1.0),
      );
      final slideT = AnimationConfig.curve.transform(
        (localMs / slideOutEndMs).clamp(0.0, 1.0),
      );
      cutDx = lerpDouble(0.0, cutSpreadX, slideT)!;
      cutDy = lerpDouble(cutStartY, cutLiftedY, liftT)!;
      cutAngle = cutAngleRad * slideT;
      cutElevation = lerpDouble(0.20, 0.72, liftT)!;
      cutShadowOpacity = AnimationConfig.shuffleShadowMaxOpacity * liftT;
      baseDx = lerpDouble(0.0, baseShiftX, slideT)!;
      baseDy = lerpDouble(0.0, -8.0, slideT)!;
      baseElevation = lerpDouble(0.20, 0.42, slideT)!;
    } else if (localMs < holdEndMs) {
      // Tahan 80 ms agar blok 1/3 atas yang tebal terbaca jelas di samping tumpukan.
      cutDx = cutSpreadX;
      cutDy = cutLiftedY;
      cutAngle = cutAngleRad;
      cutElevation = 0.72;
      baseDx = baseShiftX;
      baseDy = -8.0;
      baseElevation = 0.42;
    } else {
      final t = AnimationConfig.curve.transform(
        ((localMs - holdEndMs) / (tuckEndMs - holdEndMs)).clamp(0.0, 1.0),
      );
      cutDx = lerpDouble(cutSpreadX, 0.0, t)!;
      cutDy = lerpDouble(cutLiftedY, 0.0, t)!;
      cutAngle = cutAngleRad * (1.0 - t);
      cutElevation = lerpDouble(0.72, 0.22, t)!;
      baseDx = lerpDouble(baseShiftX, 0.0, t)!;
      baseDy = lerpDouble(-8.0, -(cutLayers * offsetPx), t)!;
      baseElevation = lerpDouble(0.42, 0.20, t)!;
      baseShadowOpacity = AnimationConfig.shuffleShadowMaxOpacity * (1.0 - t);
    }

    final baseInterleave = squareRemain > 0.001
        ? <double>[
            for (var i = 0; i < baseLayers; i++)
              (i.isEven ? -1.0 : 1.0) *
                  AnimationConfig.shuffleRiffleInterleaveOffsetPx *
                  squareRemain,
          ]
        : const <double>[];
    final cutInterleave = squareRemain > 0.001
        ? <double>[
            for (var i = 0; i < cutLayers; i++)
              ((baseLayers + i).isEven ? -1.0 : 1.0) *
                  AnimationConfig.shuffleRiffleInterleaveOffsetPx *
                  squareRemain,
          ]
        : const <double>[];

    final baseWidget = _transformedStack(
      dx: baseDx,
      dy: baseDy,
      angleRad: 0.0,
      child: Transform.scale(
        scale: squareScale,
        child: DeckStackView(
          cardWidth: widget.cardWidth,
          layerCount: baseLayers,
          elevation: baseElevation,
          shadowMaxOpacity: baseShadowOpacity,
          interleaveOffsetsPx: baseInterleave,
          backImageProvider: _sharedBackProvider,
          backCacheWidth: cacheWidth,
        ),
      ),
    );
    final cutWidget = _transformedStack(
      dx: cutDx,
      dy: cutDy,
      angleRad: cutAngle,
      child: Transform.scale(
        scale: squareScale,
        child: DeckStackView(
          cardWidth: widget.cardWidth,
          layerCount: cutLayers,
          elevation: cutElevation,
          shadowMaxOpacity: cutShadowOpacity,
          interleaveOffsetsPx: cutInterleave,
          backImageProvider: _sharedBackProvider,
          backCacheWidth: cacheWidth,
        ),
      ),
    );

    // Setelah tahan di samping (>= 250 ms), blok potong dipindahkan ke bawah tumpukan asli.
    return localMs >= holdEndMs
        ? [cutWidget, baseWidget]
        : [baseWidget, cutWidget];
  }

  Widget _transformedStack({
    required double dx,
    required double dy,
    required double angleRad,
    required Widget child,
  }) {
    return Transform.translate(
      offset: Offset(dx, dy),
      child: Transform.rotate(angle: angleRad, child: child),
    );
  }
}
