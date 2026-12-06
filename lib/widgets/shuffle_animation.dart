import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:material_ui/material_ui.dart';

import '../config/animation_config.dart';
import '../config/app_constants.dart';
import 'deck_stack_view.dart';
import 'tarot_card_view.dart';

/// Identifikasi tiap fase dalam animasi kocok visual.
enum ShufflePhaseId { entry, cut, riffle, square, finalCut }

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

/// Menghasilkan jadwal 5 fase animasi kocok yang berurutan tanpa jeda mati.
List<ShufflePhaseWindow> buildShufflePhaseWindows() {
  const t0 = 0;
  const t1 = t0 + AnimationConfig.shuffleEntryDurationMs;
  const t2 = t1 + AnimationConfig.shuffleCutDurationMs;
  const t3 = t2 + AnimationConfig.shuffleRiffleDurationMs;
  const t4 = t3 + AnimationConfig.shuffleSquareDurationMs;
  const t5 = t4 + AnimationConfig.shuffleFinalCutDurationMs;
  return const [
    ShufflePhaseWindow(phase: ShufflePhaseId.entry, startMs: t0, endMs: t1),
    ShufflePhaseWindow(phase: ShufflePhaseId.cut, startMs: t1, endMs: t2),
    ShufflePhaseWindow(phase: ShufflePhaseId.riffle, startMs: t2, endMs: t3),
    ShufflePhaseWindow(phase: ShufflePhaseId.square, startMs: t3, endMs: t4),
    ShufflePhaseWindow(phase: ShufflePhaseId.finalCut, startMs: t4, endMs: t5),
  ];
}

/// Jumlah lapisan pada belahan kiri, belahan kanan, dan tumpukan tengah saat riffle.
class ShuffleRiffleCounts {
  const ShuffleRiffleCounts({
    required this.leftLayers,
    required this.rightLayers,
    required this.centerLayers,
    required this.leftLaunched,
    required this.rightLaunched,
    required this.leftLanded,
    required this.rightLanded,
  });

  final int leftLayers;
  final int rightLayers;
  final int centerLayers;
  final int leftLaunched;
  final int rightLaunched;
  final int leftLanded;
  final int rightLanded;
}

/// Menghitung ketebalan visual belahan kiri, kanan, dan tengah dari waktu lokal riffle.
ShuffleRiffleCounts computeShuffleRiffleCounts(double riffleElapsedMs) {
  const perSide = AnimationConfig.shuffleCardsPerSide;
  const interval = AnimationConfig.shuffleRiffleSideIntervalMs;
  const halfStep = interval ~/ 2;
  const flightMs = AnimationConfig.shuffleRiffleCardFlightMs;
  const totalLayers = AnimationConfig.shuffleStackLayers;
  final halfMax = (totalLayers / 2).ceil();

  var leftLaunched = 0;
  var rightLaunched = 0;
  var leftLanded = 0;
  var rightLanded = 0;

  for (var k = 0; k < perSide; k++) {
    final leftStart = k * interval;
    final rightStart = k * interval + halfStep;
    if (riffleElapsedMs >= leftStart) leftLaunched++;
    if (riffleElapsedMs >= rightStart) rightLaunched++;
    if (riffleElapsedMs >= leftStart + flightMs) leftLanded++;
    if (riffleElapsedMs >= rightStart + flightMs) rightLanded++;
  }

  final leftLayers = ((perSide - leftLaunched) / perSide * halfMax)
      .ceil()
      .clamp(0, halfMax);
  final rightLayers = ((perSide - rightLaunched) / perSide * halfMax)
      .ceil()
      .clamp(0, halfMax);
  final landedTotal = leftLanded + rightLanded;
  final centerLayers = landedTotal >= perSide * 2
      ? totalLayers
      : (landedTotal / (perSide * 2) * totalLayers).round().clamp(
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
  );
}

/// Animasi kocok visual 5 fase (~2,4 detik) dengan tumpukan berlapis fisik,
/// satu bayangan terpadu, riffle bergantian kiri-kanan, rapikan, dan potong akhir blok tebal.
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
    if (elapsedMs < squareEnd) {
      return _buildSquarePhase(
        localMs: elapsedMs - riffleEnd,
        cacheWidth: cacheWidth,
      );
    }
    return _buildFinalCutPhase(
      localMs: elapsedMs - squareEnd,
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
    final totalLayers = AnimationConfig.shuffleStackLayers;
    final leftLayers = totalLayers ~/ 2;
    final rightLayers = totalLayers - leftLayers;
    final spreadX =
        widget.cardWidth * AnimationConfig.shuffleCutSpreadFactor * t;
    final cutAngleRad = AnimationConfig.shuffleCutAngleDeg * math.pi / 180.0;
    final rightStartY = -(leftLayers * AnimationConfig.shuffleStackLayerOffsetPx);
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

    const perSide = AnimationConfig.shuffleCardsPerSide;
    const interval = AnimationConfig.shuffleRiffleSideIntervalMs;
    const halfStep = interval ~/ 2;
    const flightMs = AnimationConfig.shuffleRiffleCardFlightMs;

    final flying = <_FlyingRiffleCard>[];
    for (var k = 0; k < perSide; k++) {
      final leftStart = k * interval;
      if (localMs >= leftStart && localMs < leftStart + flightMs) {
        flying.add(
          _FlyingRiffleCard(
            slotIndex: k * 2,
            isRightHalf: false,
            startMs: leftStart,
            cardT: AnimationConfig.curve.transform(
              ((localMs - leftStart) / flightMs).clamp(0.0, 1.0),
            ),
          ),
        );
      }
      final rightStart = k * interval + halfStep;
      if (localMs >= rightStart && localMs < rightStart + flightMs) {
        flying.add(
          _FlyingRiffleCard(
            slotIndex: k * 2 + 1,
            isRightHalf: true,
            startMs: rightStart,
            cardT: AnimationConfig.curve.transform(
              ((localMs - rightStart) / flightMs).clamp(0.0, 1.0),
            ),
          ),
        );
      }
    }
    flying.sort((a, b) => a.startMs.compareTo(b.startMs));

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
          cutAngleRad: cutAngleRad,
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
    required double cutAngleRad,
    required int originLayers,
    required int centerLayers,
    required int cacheWidth,
  }) {
    final spreadSide = card.isRightHalf ? 1.0 : -1.0;
    final t = card.cardT;
    final arc = math.sin(t * math.pi);
    final jitter = _jitters[card.slotIndex];

    // Lepas dari sudut dalam belahan menuju puncak tumpukan tengah dalam busur pendek.
    final startX = spreadSide * (spreadX - widget.cardWidth * 0.08);
    final startY = -(originLayers * AnimationConfig.shuffleStackLayerOffsetPx);
    final endX =
        spreadSide * AnimationConfig.shuffleRiffleInterleaveOffsetPx;
    final endY = -(centerLayers * AnimationConfig.shuffleStackLayerOffsetPx);

    // Jitter acak dikalikan arc agar bernilai tepat 0 pada tumpukan diam saat awal & akhir.
    final dx = lerpDouble(startX, endX, t)! + jitter.dx * arc;
    final dy =
        lerpDouble(startY, endY, t)! -
        arc * AnimationConfig.shuffleRiffleArcHeightPx +
        jitter.dy * arc;
    final angleRad =
        lerpDouble(-spreadSide * cutAngleRad, 0.0, t)! +
        jitter.angleRad * arc;
    final tiltXRad = -arc * 0.18;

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
              elevation: arc * 0.45,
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
    final elevation = 0.22 - 0.14 * squashWave;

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
    required int cacheWidth,
  }) {
    final raw = (localMs / AnimationConfig.shuffleFinalCutDurationMs).clamp(
      0.0,
      1.0,
    );
    const totalLayers = AnimationConfig.shuffleStackLayers;
    final cutLayers = (totalLayers * AnimationConfig.shuffleFinalCutFraction)
        .round()
        .clamp(1, totalLayers - 1);
    final baseLayers = totalLayers - cutLayers;

    if (raw >= 0.80) {
      final bRaw = ((raw - 0.80) / 0.20).clamp(0.0, 1.0);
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

    if (raw < 0.22) {
      final t = AnimationConfig.curve.transform((raw / 0.22).clamp(0.0, 1.0));
      cutDy = lerpDouble(cutStartY, cutLiftedY, t)!;
      cutElevation = lerpDouble(0.20, 0.72, t)!;
      cutShadowOpacity = AnimationConfig.shuffleShadowMaxOpacity * t;
    } else if (raw < 0.48) {
      final t = AnimationConfig.curve.transform(
        ((raw - 0.22) / 0.26).clamp(0.0, 1.0),
      );
      cutDx = lerpDouble(0.0, cutSpreadX, t)!;
      cutDy = cutLiftedY;
      cutAngle = cutAngleRad * t;
      cutElevation = 0.72;
      baseDx = lerpDouble(0.0, baseShiftX, t)!;
      baseDy = lerpDouble(0.0, -10.0, t)!;
      baseElevation = lerpDouble(0.20, 0.42, t)!;
    } else {
      final t = AnimationConfig.curve.transform(
        ((raw - 0.48) / 0.32).clamp(0.0, 1.0),
      );
      cutDx = lerpDouble(cutSpreadX, 0.0, t)!;
      cutDy = lerpDouble(cutLiftedY, 0.0, t)!;
      cutAngle = cutAngleRad * (1.0 - t);
      cutElevation = lerpDouble(0.72, 0.22, t)!;
      baseDx = lerpDouble(baseShiftX, 0.0, t)!;
      baseDy = lerpDouble(-10.0, -(cutLayers * offsetPx), t)!;
      baseElevation = lerpDouble(0.42, 0.20, t)!;
      baseShadowOpacity = AnimationConfig.shuffleShadowMaxOpacity * (1.0 - t);
    }

    final baseWidget = _transformedStack(
      dx: baseDx,
      dy: baseDy,
      angleRad: 0.0,
      child: DeckStackView(
        cardWidth: widget.cardWidth,
        layerCount: baseLayers,
        elevation: baseElevation,
        shadowMaxOpacity: baseShadowOpacity,
        backImageProvider: _sharedBackProvider,
        backCacheWidth: cacheWidth,
      ),
    );
    final cutWidget = _transformedStack(
      dx: cutDx,
      dy: cutDy,
      angleRad: cutAngle,
      child: DeckStackView(
        cardWidth: widget.cardWidth,
        layerCount: cutLayers,
        elevation: cutElevation,
        shadowMaxOpacity: cutShadowOpacity,
        backImageProvider: _sharedBackProvider,
        backCacheWidth: cacheWidth,
      ),
    );

    // Setelah terpisah ke samping (>= 0.48), blok potong dipindahkan ke bawah sisa tumpukan.
    return raw >= 0.48 ? [cutWidget, baseWidget] : [baseWidget, cutWidget];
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
