import 'package:material_ui/material_ui.dart';

import 'app_theme.dart';

/// Seluruh angka durasi, jarak, skala, dan kurva animasi berada di sini
/// agar mudah dituning tanpa menyentuh logika atau widget.
abstract final class AnimationConfig {
  static const int shuffleDurationMs = 2400;
  static const int shuffleCardsPerSide = 14;
  static const int shuffleAnimatedCards = shuffleCardsPerSide * 2;
  static const double shufflePhaseMasukEnd = 0.125;
  static const double shufflePhaseCutEnd = 0.292;
  static const double shufflePhaseRiffleEnd = 0.667;
  static const double shufflePhaseSquareEnd = 0.833;
  static const double shuffleEntryOffsetY = -48.0;
  static const double shuffleEntryScale = 1.06;
  static const double shuffleCutSpreadFactor = 0.76;
  static const double shuffleCutAngleDeg = 6.0;
  static const double shuffleRiffleArcHeightPx = 30.0;
  static const double shuffleJitterMaxDeg = 1.5;
  static const double shuffleJitterMaxPx = 2.0;
  static const double shuffleSquareScale = 0.98;
  static const double shuffleFinalCutSpreadFactor = 0.72;
  static const double shuffleFinalCutLiftPx = -24.0;
  static const double shuffleFinalCutAngleDeg = 4.0;
  static const double shufflePerspectiveDepth = 0.0012;

  static const double shuffleDeckCardWidth = 148.0;

  static const int dealDeckSlideDurationMs = 360;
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
  static const double meaningPanelSlideOffsetX = 16.0;
  static const int cardCrossFadeDurationMs = 200;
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
  static Duration get cardCrossFadeDuration =>
      const Duration(milliseconds: cardCrossFadeDurationMs);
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
