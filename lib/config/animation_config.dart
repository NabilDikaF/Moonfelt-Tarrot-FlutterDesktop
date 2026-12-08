import 'package:material_ui/material_ui.dart';

import 'app_theme.dart';

/// Seluruh angka durasi, jarak, skala, dan kurva animasi berada di sini
/// agar mudah dituning tanpa menyentuh logika atau widget.
abstract final class AnimationConfig {
  static const int shuffleStackLayers = 12;
  static const double shuffleStackLayerOffsetPx = 1.4;
  static const double shuffleStackEdgeStrokePx = 0.6;
  static const int shuffleStackEdgeLineStep = 3;
  static const double shuffleShadowMaxOpacity = 0.35;

  static const int shuffleEntryDurationMs = 160;
  static const int shuffleCutDurationMs = 240;
  static const int shuffleRiffleDurationMs = 1350;
  static const int shuffleSquareDurationMs = 120;
  static const int shuffleSquareFinalCutOverlapMs = 100;
  static const int shuffleFinalCutDurationMs = 600;
  static const int shuffleFinalCutHoldMs = 80;
  static const int shuffleExitOverlapMs = 150;
  static const int shuffleDurationMs =
      shuffleEntryDurationMs +
      shuffleCutDurationMs +
      shuffleRiffleDurationMs +
      shuffleSquareDurationMs -
      shuffleSquareFinalCutOverlapMs +
      shuffleFinalCutDurationMs -
      shuffleExitOverlapMs;

  static const int shuffleCardsPerSide = 12;
  static const int shuffleAnimatedCards = shuffleCardsPerSide * 2;
  static const int shuffleRiffleStepMs = 50;
  static const int shuffleRiffleCardFlightMs = 200;
  static const int shuffleRiffleMaxConcurrentCards = 4;
  static const double shuffleRiffleInterleaveOffsetPx = 1.5;

  static const double shufflePhaseMasukEnd =
      shuffleEntryDurationMs / shuffleDurationMs;
  static const double shufflePhaseCutEnd =
      (shuffleEntryDurationMs + shuffleCutDurationMs) / shuffleDurationMs;
  static const double shufflePhaseRiffleEnd =
      (shuffleEntryDurationMs + shuffleCutDurationMs + shuffleRiffleDurationMs) /
      shuffleDurationMs;
  static const double shufflePhaseSquareEnd =
      (shuffleEntryDurationMs +
          shuffleCutDurationMs +
          shuffleRiffleDurationMs +
          shuffleSquareDurationMs) /
      shuffleDurationMs;

  static const double shuffleEntryOffsetY = -44.0;
  static const double shuffleEntryScale = 1.05;
  static const double shuffleCutSpreadFactor = 0.68;
  static const double shuffleCutAngleDeg = 8.0;
  static const double shuffleRiffleArcHeightPx = 14.0;
  static const double shuffleRiffleMaxCardRotDeg = 2.0;
  static const double shuffleJitterMaxDeg = 1.5;
  static const double shuffleJitterMaxPx = 0.8;
  static const double shuffleSquareScale = 0.98;
  static const double shuffleFinalCutFraction = 1 / 3;
  static const double shuffleFinalCutSpreadFactor = 0.60;
  static const double shuffleFinalCutBaseShiftFactor = 0.45;
  static const double shuffleFinalCutLiftPx = -26.0;
  static const double shuffleFinalCutAngleDeg = 2.5;
  static const double shuffleFinalCutBouncePx = 3.0;
  static const double shufflePerspectiveDepth = 0.0012;

  static const double shuffleDeckCardWidth = 148.0;

  static const int dealDeckSlideDurationMs = 450;
  static const int dealFirstCardOverlapMs = 100;
  static const Curve dealDeckSlideCurve = Curves.easeInOutQuad;
  static const double dealDeckPeekFraction = 0.45;
  static const int dealCardFlightMinMs = 260;
  static const int dealCardFlightMaxMs = 320;
  static const double dealCardArcPeakPx = 24.0;
  static const double dealCardStartRotDegMax = 8.0;
  static const double dealCardStartScale = 1.08;
  static const int dealCardIntervalMinMs = 45;
  static const int dealCardIntervalMaxMs = 65;
  static const int dealCardIntervalJitterMs = 15;
  static const int dealRowPauseMinMs = 80;
  static const int dealRowPauseMaxMs = 120;
  static const int dealVisibleTargetTotalMs = 2500;
  static const int dealDeckFadeOutMs = 180;
  static const int flightStaggerMs = 45;

  static const double hoverLiftPx = 10.0;
  static const double hoverScale = 1.05;
  static const int hoverDurationMs = 150;

  static const int flightDurationMs = 450;
  static const double flightArcHeightPx = 28.0;

  static const int focusDurationMs = 700;
  static const double focusStartScale = 0.78;
  static const double focusStartOffsetY = 56.0;

  static const int flipDurationMs = 600;
  static const double flipLiftPx = 12.0;

  static const int captionFadeDurationMs = 280;
  static const int splitTransitionDurationMs = 500;
  static const int meaningPanelRevealDurationMs = 200;
  static const int meaningPanelFadeOutDurationMs = 90;
  static const int meaningPanelFadeInDurationMs = 140;
  static const double meaningPanelSlideOffsetX = 16.0;
  static const int cardSwitchDurationMs = 160;
  static const double cardSwitchStartScale = 0.97;
  static const double cardSwitchOffsetY = 6.0;
  static const double miniCardActiveLiftPx = 6.0;
  static const int toggleDurationMs = 180;
  static const int slotGlowDurationMs = 320;
  static const int ornamentRotationSec = 90;
  static const int starTwinkleMs = 3600;

  static const double tableTiltDegMax = 1.5;

  static const double scrollWheelMultiplier = 1.2;
  static const int scrollSmoothDurationMs = 180;
  static const double scrollKeyStepPx = 160.0;

  // Satu kurva easing dasar untuk seluruh gerak, plus spring untuk pendaratan kartu.
  static const Curve curve = Curves.easeOutCubic;
  static const Curve landingSpringCurve = Curves.easeOutBack;
  static const Color accentColor = AppTheme.accent;

  static Duration get shuffleDuration =>
      const Duration(milliseconds: shuffleDurationMs);
  static Duration get dealDeckSlideDuration =>
      const Duration(milliseconds: dealDeckSlideDurationMs);
  static Duration get hoverDuration =>
      const Duration(milliseconds: hoverDurationMs);
  static Duration get flightDuration =>
      const Duration(milliseconds: flightDurationMs);
  static Duration get focusDuration =>
      const Duration(milliseconds: focusDurationMs);
  static Duration get flipDuration =>
      const Duration(milliseconds: flipDurationMs);
  static Duration get captionFadeDuration =>
      const Duration(milliseconds: captionFadeDurationMs);
  static Duration get splitTransitionDuration =>
      const Duration(milliseconds: splitTransitionDurationMs);
  static Duration get meaningPanelRevealDuration =>
      const Duration(milliseconds: meaningPanelRevealDurationMs);
  static Duration get meaningPanelFadeOutDuration =>
      const Duration(milliseconds: meaningPanelFadeOutDurationMs);
  static Duration get meaningPanelFadeInDuration =>
      const Duration(milliseconds: meaningPanelFadeInDurationMs);
  static Duration get cardSwitchDuration =>
      const Duration(milliseconds: cardSwitchDurationMs);
  static Duration get toggleDuration =>
      const Duration(milliseconds: toggleDurationMs);
  static Duration get slotGlowDuration =>
      const Duration(milliseconds: slotGlowDurationMs);
  static Duration get ornamentRotationDuration =>
      const Duration(seconds: ornamentRotationSec);
  static Duration get starTwinkleDuration =>
      const Duration(milliseconds: starTwinkleMs);
  static Duration get scrollSmoothDuration =>
      const Duration(milliseconds: scrollSmoothDurationMs);
}
