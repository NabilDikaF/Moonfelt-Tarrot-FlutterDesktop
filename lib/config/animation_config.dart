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

  static const int dealStaggerMs = 12;
  static const int dealRowDelayMs = 45;
  static const int dealCardDurationMs = 320;
  static const double dealStartOffsetY = -48.0;
  static const double dealStartScale = 0.85;

  /// Menghitung total durasi animasi sebar berdasarkan jumlah baris dan kolom.
  static Duration dealTotalDuration({
    required int totalRows,
    required int columns,
  }) {
    final safeRows = totalRows > 0 ? totalRows : 1;
    final safeCols = columns > 0 ? columns : 1;
    final totalMs =
        (safeRows - 1) * dealRowDelayMs +
        (safeCols - 1) * dealStaggerMs +
        dealCardDurationMs;
    return Duration(milliseconds: totalMs);
  }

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
  static Duration get dealCardDuration =>
      const Duration(milliseconds: dealCardDurationMs);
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
