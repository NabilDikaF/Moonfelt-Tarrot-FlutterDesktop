// TODO(remove): Flag diagnostik sementara untuk melokalisasi log Impeller
// `Contents::SetInheritedOpacity` pada alur fokus-arti (V12).
abstract final class DebugFlags {
  // TODO(remove): Matikan semua fade/opacity diagnostik sekaligus.
  static const bool noFadeAll = bool.fromEnvironment(
    'NO_FADE_ALL',
    defaultValue: false,
  );

  // TODO(remove): Ganti kartu aktif besar instan tanpa AnimatedSwitcher/FadeTransition.
  static const bool noFadeCard =
      noFadeAll || bool.fromEnvironment('NO_FADE_CARD', defaultValue: false);

  // TODO(remove): Matikan opacity pada peralihan fokus dan deret besar ke split.
  static const bool noFadeSplit =
      noFadeAll || bool.fromEnvironment('NO_FADE_SPLIT', defaultValue: false);

  // TODO(remove): Matikan animasi container pada kartu mini (tidak ada Opacity di _MiniStripCard).
  static const bool noFadeMini =
      noFadeAll || bool.fromEnvironment('NO_FADE_MINI', defaultValue: false);
}
