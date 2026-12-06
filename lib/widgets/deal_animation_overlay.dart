import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:material_ui/material_ui.dart';

import '../config/animation_config.dart';
import '../config/app_constants.dart';
import '../config/app_theme.dart';
import '../models/drawn_card.dart';
import 'card_grid.dart';
import 'deck_stack_view.dart';
import 'tarot_card_view.dart';

/// Rencana penerbangan satu kartu saat animasi sebar v2.
class DealCardPlan {
  const DealCardPlan({
    required this.gridIndex,
    required this.tablePosition,
    required this.targetRect,
    required this.targetTiltRad,
    required this.startAngleRad,
    required this.startMs,
    required this.durationMs,
  });

  final int gridIndex;
  final int tablePosition;
  final Rect targetRect;
  final double targetTiltRad;
  final double startAngleRad;
  final int startMs;
  final int durationMs;

  int get endMs => startMs + durationMs;
}

/// Jadwal lengkap animasi sebar: geser tumpukan ke tepi atas + kartu terbang satu per satu.
class DealSchedule {
  const DealSchedule({
    required this.metrics,
    required this.topDeckCenter,
    required this.plans,
    required this.lastLaunchMs,
    required this.totalMs,
  });

  final CardGridLayoutMetrics metrics;
  final Offset topDeckCenter;
  final List<DealCardPlan> plans;
  final int lastLaunchMs;
  final int totalMs;
}

/// Menghitung jadwal animasi sebar untuk kartu yang tampak di viewport awal.
DealSchedule buildDealSchedule({
  required Size viewportSize,
  required List<DrawnCard> deck,
  required List<double> tableTilts,
  math.Random? random,
}) {
  final rng = random ?? math.Random.secure();
  final metrics = CardGridLayoutMetrics.compute(
    maxWidth: viewportSize.width,
    cardCount: deck.length,
  );
  final estimatedGridHeight = math.max(
    180.0,
    viewportSize.height -
        AppTheme.tableHeaderHeight -
        AppTheme.slotBarEstimatedHeight,
  );
  final visibleIndices = metrics.visibleIndicesForViewportHeight(
    estimatedGridHeight,
  );
  final topDeckCenterY =
      metrics.cardHeight * (AnimationConfig.dealDeckPeekFraction - 0.5);
  final topDeckCenter = Offset(viewportSize.width / 2, topDeckCenterY);

  if (visibleIndices.isEmpty) {
    return DealSchedule(
      metrics: metrics,
      topDeckCenter: topDeckCenter,
      plans: const [],
      lastLaunchMs: AnimationConfig.dealDeckSlideDurationMs,
      totalMs: AnimationConfig.dealDeckSlideDurationMs,
    );
  }

  final rawStarts = <int>[];
  final durations = <int>[];
  final startAngles = <double>[];
  var cursorMs = 0;
  var prevRow = visibleIndices.first ~/ metrics.columns;
  var maxDurationMs = AnimationConfig.dealCardFlightMinMs;

  for (var k = 0; k < visibleIndices.length; k++) {
    final idx = visibleIndices[k];
    final row = idx ~/ metrics.columns;
    final col = idx % metrics.columns;
    if (k > 0) {
      final baseInterval = _randRange(
        rng,
        AnimationConfig.dealCardIntervalMinMs,
        AnimationConfig.dealCardIntervalMaxMs,
      );
      final jitter =
          rng.nextInt(AnimationConfig.dealCardIntervalJitterMs * 2 + 1) -
          AnimationConfig.dealCardIntervalJitterMs;
      var step = math.max(20, baseInterval + jitter);
      if (row != prevRow) {
        step += _randRange(
          rng,
          AnimationConfig.dealRowPauseMinMs,
          AnimationConfig.dealRowPauseMaxMs,
        );
      }
      cursorMs += step;
    }
    prevRow = row;

    final flightMs = _randRange(
      rng,
      AnimationConfig.dealCardFlightMinMs,
      AnimationConfig.dealCardFlightMaxMs,
    );
    maxDurationMs = math.max(maxDurationMs, flightMs);
    rawStarts.add(cursorMs);
    durations.add(flightMs);

    final colOffset = metrics.columns > 1
        ? ((col / (metrics.columns - 1)) * 2.0 - 1.0)
        : 0.0;
    final mag =
        AnimationConfig.dealCardStartRotDegMax *
        (0.45 + 0.55 * rng.nextDouble());
    final deg = colOffset == 0.0
        ? (rng.nextBool() ? mag : -mag)
        : colOffset.sign * mag;
    startAngles.add(deg * math.pi / 180.0);
  }

  final rawLastStart = rawStarts.isEmpty ? 0 : rawStarts.last;
  var rawLastEnd = 0;
  for (var k = 0; k < rawStarts.length; k++) {
    rawLastEnd = math.max(rawLastEnd, rawStarts[k] + durations[k]);
  }

  final targetSpan = AnimationConfig.dealVisibleTargetTotalMs;
  final scale =
      (rawLastStart > 0 && rawLastEnd > targetSpan && targetSpan > maxDurationMs)
      ? (targetSpan - maxDurationMs) / rawLastStart
      : 1.0;

  // Kartu pertama mulai keluar 100 ms sebelum tumpukan tiba di tepi atas agar transisi menyatu.
  final firstCardStartMs = math.max(
    0,
    AnimationConfig.dealDeckSlideDurationMs -
        AnimationConfig.dealFirstCardOverlapMs,
  );
  final plans = <DealCardPlan>[];
  var lastLaunchMs = firstCardStartMs;
  var lastLandMs = AnimationConfig.dealDeckSlideDurationMs;

  for (var k = 0; k < visibleIndices.length; k++) {
    final idx = visibleIndices[k];
    final startMs = firstCardStartMs + (rawStarts[k] * scale).round();
    final durationMs = durations[k];
    final targetRect = metrics
        .cardRectInGrid(idx)
        .shift(const Offset(0, AppTheme.tableHeaderHeight));
    final tiltDeg = idx < tableTilts.length ? tableTilts[idx] : 0.0;

    plans.add(
      DealCardPlan(
        gridIndex: idx,
        tablePosition: deck[idx].tablePosition,
        targetRect: targetRect,
        targetTiltRad: tiltDeg * math.pi / 180.0,
        startAngleRad: startAngles[k],
        startMs: startMs,
        durationMs: durationMs,
      ),
    );
    lastLaunchMs = math.max(lastLaunchMs, startMs);
    lastLandMs = math.max(lastLandMs, startMs + durationMs);
  }

  final totalMs = math.max(
    lastLandMs,
    lastLaunchMs + AnimationConfig.dealDeckFadeOutMs,
  );
  return DealSchedule(
    metrics: metrics,
    topDeckCenter: topDeckCenter,
    plans: plans,
    lastLaunchMs: lastLaunchMs,
    totalMs: totalMs,
  );
}

int _randRange(math.Random rng, int min, int max) {
  if (max <= min) return min;
  return min + rng.nextInt(max - min + 1);
}

/// Overlay animasi sebar v2: tumpukan bergeser ke tepi atas meja lalu kartu
/// viewport terbang satu per satu ke posisi grid. Klik atau Space melewatinya.
class DealAnimationOverlay extends StatefulWidget {
  const DealAnimationOverlay({
    super.key,
    required this.deck,
    required this.tableTilts,
    required this.onCardsLanded,
    required this.onComplete,
    required this.onSkip,
    this.backImageProvider,
  });

  final List<DrawnCard> deck;
  final List<double> tableTilts;
  final ValueChanged<List<int>> onCardsLanded;
  final VoidCallback onComplete;
  final VoidCallback onSkip;
  final ImageProvider? backImageProvider;

  @override
  State<DealAnimationOverlay> createState() => _DealAnimationOverlayState();
}

class _DealAnimationOverlayState extends State<DealAnimationOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final ImageProvider _sharedBackProvider;
  final Set<int> _reportedLandedPositions = {};
  DealSchedule? _schedule;
  Size? _lastSize;
  bool _finished = false;

  @override
  void initState() {
    super.initState();
    _sharedBackProvider =
        widget.backImageProvider ?? const AssetImage(AppConstants.cardBackAsset);
    _controller = AnimationController(
      vsync: this,
      duration: Duration(
        milliseconds:
            AnimationConfig.dealDeckSlideDurationMs +
            AnimationConfig.dealVisibleTargetTotalMs,
      ),
    );
    _controller.addListener(_onTick);
    _controller.addStatusListener(_onStatusChanged);
    _controller.forward();
  }

  void _ensureSchedule(Size size) {
    if (_schedule != null && _lastSize == size) {
      return;
    }
    _lastSize = size;
    final built = buildDealSchedule(
      viewportSize: size,
      deck: widget.deck,
      tableTilts: widget.tableTilts,
    );
    _schedule = built;
    final targetDuration = Duration(milliseconds: math.max(1, built.totalMs));
    if (_controller.duration != targetDuration) {
      _controller.duration = targetDuration;
      if (!_finished) {
        _controller.forward(from: _controller.value);
      }
    }
  }

  void _onTick() {
    if (!mounted || _finished || _schedule == null) return;
    final schedule = _schedule!;
    final elapsedMs = _controller.value * schedule.totalMs;
    final newlyLanded = <int>[];
    for (final plan in schedule.plans) {
      if (elapsedMs >= plan.endMs &&
          !_reportedLandedPositions.contains(plan.tablePosition)) {
        _reportedLandedPositions.add(plan.tablePosition);
        newlyLanded.add(plan.tablePosition);
      }
    }
    if (newlyLanded.isNotEmpty) {
      widget.onCardsLanded(newlyLanded);
    }
  }

  void _onStatusChanged(AnimationStatus status) {
    if (!mounted) return;
    if (status == AnimationStatus.completed && !_finished) {
      _finished = true;
      widget.onComplete();
    }
  }

  void _handleSkip() {
    if (_finished) return;
    _finished = true;
    _controller.stop();
    widget.onSkip();
  }

  Offset _deckCenterAt(double ms, Size size, DealSchedule schedule) {
    final slideDuration = AnimationConfig.dealDeckSlideDurationMs;
    final startCenter = Offset(size.width / 2, size.height / 2);
    if (slideDuration <= 0 || ms >= slideDuration) {
      return schedule.topDeckCenter;
    }
    final t = AnimationConfig.dealDeckSlideCurve.transform(
      (ms / slideDuration).clamp(0.0, 1.0),
    );
    return Offset.lerp(startCenter, schedule.topDeckCenter, t)!;
  }

  @override
  void dispose() {
    _controller.removeListener(_onTick);
    _controller.removeStatusListener(_onStatusChanged);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _handleSkip,
      child: ClipRect(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final size = constraints.biggest;
            _ensureSchedule(size);
            final schedule = _schedule!;

            return AnimatedBuilder(
              animation: _controller,
              builder: (context, _) {
                final elapsedMs = _controller.value * schedule.totalMs;
                final slideDuration = AnimationConfig.dealDeckSlideDurationMs;
                final metrics = schedule.metrics;
                final cacheWidth = (metrics.cardWidth * 2).round().clamp(140, 360);

                // Hitung posisi, ukuran, jumlah lapisan, dan opasitas tumpukan di tepi atas.
                final double deckOpacity;
                final int stackLayers;
                final Offset deckCenter;
                final double deckCardWidth;
                final double deckElevation;

                final totalCards = math.max(1, schedule.plans.length);
                var launchedCount = 0;
                for (final plan in schedule.plans) {
                  if (elapsedMs >= plan.startMs) launchedCount++;
                }
                final remainingRatio =
                    (totalCards - launchedCount) / totalCards;
                stackLayers = math.max(
                  1,
                  (remainingRatio * AnimationConfig.shuffleStackLayers).ceil(),
                );

                if (elapsedMs < slideDuration) {
                  final t = AnimationConfig.dealDeckSlideCurve.transform(
                    (elapsedMs / slideDuration).clamp(0.0, 1.0),
                  );
                  final startCenter = Offset(size.width / 2, size.height / 2);
                  deckCenter = Offset.lerp(
                    startCenter,
                    schedule.topDeckCenter,
                    t,
                  )!;
                  deckCardWidth = lerpDouble(
                    AnimationConfig.shuffleDeckCardWidth,
                    metrics.cardWidth,
                    t,
                  )!;
                  deckOpacity = 1.0;
                  deckElevation = lerpDouble(0.32, 0.12, t)!;
                } else {
                  deckCenter = schedule.topDeckCenter;
                  deckCardWidth = metrics.cardWidth;
                  deckElevation = 0.12;

                  if (elapsedMs >= schedule.lastLaunchMs) {
                    final fadeRaw =
                        ((elapsedMs - schedule.lastLaunchMs) /
                                AnimationConfig.dealDeckFadeOutMs)
                            .clamp(0.0, 1.0);
                    deckOpacity = 1.0 - AnimationConfig.curve.transform(fadeRaw);
                  } else {
                    deckOpacity = 1.0;
                  }
                }

                final deckCardHeight = deckCardWidth / AppConstants.cardAspectRatio;
                final settleWave =
                    elapsedMs < AnimationConfig.shuffleExitOverlapMs
                    ? math.sin(
                        (elapsedMs / AnimationConfig.shuffleExitOverlapMs)
                                .clamp(0.0, 1.0) *
                            math.pi,
                      )
                    : 0.0;
                final deckSettleScale = 1.0 - 0.015 * settleWave;

                return Stack(
                  clipBehavior: Clip.none,
                  children: [
                    if (deckOpacity > 0.01)
                      Positioned(
                        left: deckCenter.dx - deckCardWidth / 2,
                        top: deckCenter.dy - deckCardHeight / 2,
                        width: deckCardWidth,
                        height: deckCardHeight,
                        child: Opacity(
                          opacity: deckOpacity.clamp(0.0, 1.0),
                          child: Transform.scale(
                            scale: deckSettleScale,
                            child: DeckStackView(
                              cardWidth: deckCardWidth,
                              layerCount: stackLayers,
                              elevation: deckElevation,
                              layerOffsetPx:
                                  AnimationConfig.shuffleStackLayerOffsetPx *
                                  (deckCardWidth /
                                      AnimationConfig.shuffleDeckCardWidth),
                              backImageProvider: _sharedBackProvider,
                              backCacheWidth: cacheWidth,
                            ),
                          ),
                        ),
                      ),
                    for (final plan in schedule.plans)
                      if (elapsedMs >= plan.startMs &&
                          elapsedMs < plan.endMs &&
                          !_reportedLandedPositions.contains(
                            plan.tablePosition,
                          ))
                        _buildFlyingCard(
                          plan: plan,
                          elapsedMs: elapsedMs,
                          startCenter: _deckCenterAt(
                            plan.startMs.toDouble(),
                            size,
                            schedule,
                          ),
                          cacheWidth: cacheWidth,
                        ),
                  ],
                );
              },
            );
          },
        ),
      ),
    );
  }

  Widget _buildFlyingCard({
    required DealCardPlan plan,
    required double elapsedMs,
    required Offset startCenter,
    required int cacheWidth,
  }) {
    final raw = ((elapsedMs - plan.startMs) / plan.durationMs).clamp(0.0, 1.0);
    final t = AnimationConfig.curve.transform(raw);
    final targetCenter = plan.targetRect.center;
    final linearCenter = Offset.lerp(startCenter, targetCenter, t)!;
    final arc = math.sin(t * math.pi);
    final currentCenter = Offset(
      linearCenter.dx,
      linearCenter.dy - arc * AnimationConfig.dealCardArcPeakPx,
    );
    final angle = lerpDouble(plan.startAngleRad, plan.targetTiltRad, t)!;
    final scale = lerpDouble(AnimationConfig.dealCardStartScale, 1.0, t)!;
    final elevation = lerpDouble(0.85, 0.15, t)!;

    return Positioned(
      left: currentCenter.dx - plan.targetRect.width / 2,
      top: currentCenter.dy - plan.targetRect.height / 2,
      width: plan.targetRect.width,
      height: plan.targetRect.height,
      child: RepaintBoundary(
        child: Transform.scale(
          scale: scale,
          child: Transform.rotate(
            angle: angle,
            child: TarotCardView(
              isFaceUp: false,
              backImageProvider: _sharedBackProvider,
              backCacheWidth: cacheWidth,
              elevation: elevation,
            ),
          ),
        ),
      ),
    );
  }
}
