import 'dart:ui' show lerpDouble;

import 'package:material_ui/material_ui.dart';

/// Token visual "Midnight Velvet" terpusat untuk Arcana Table.
/// Semua warna, tipografi, radius, bayangan, dan jarak harus diambil dari kelas ini.
abstract final class AppTheme {
  static const String displayFont = 'Cinzel';
  static const String bodyFont = 'PlusJakartaSans';

  // Satu konstanta dasar warna meja (alternatif yang tercatat: #2A0F1A).
  static const Color tableBase = Color(0xFF0E1F1B);
  static const Color tableCenter = Color(0xFF17312B);
  static const Color tableEdge = Color(0xFF07110F);
  static const Color spotlightWarm = Color(0x26E8C48E);
  static const Color vignetteEdge = Color(0x8C000000); // hitam 55%

  static const Color cardBackBase = Color(0xFF14121F);
  static const Color accent = Color(0xFFE8A860);
  static const Color accentHover = Color(0xFFF0B774);
  static const Color accentGlow = Color(0x4DE8A860);
  static const Color accentMuted = Color(0x59E8A860);
  static const Color accentSubtle = Color(0x29E8A860);
  static const Color accentTransparent = Color(0x00E8A860);
  static const Color transparent = Color(0x00000000);

  // Permukaan kaca: sedikit lebih terang dari meja agar terbaca jelas sebagai panel.
  static const Color glassFill = Color(0xBA202631);
  static const Color glassHighlight = Color(0x1CFFFFFF);
  static const Color glassTopHighlight = Color(0x2EFFFFFF);
  static const double glassBlurSigma = 16.0;
  static const Color slotRecessedFill = Color(0x73090C11);
  static const Color slotRecessedDeep = Color(0x9905070A);
  static const Color dialogScrim = Color(0xBF05070A);

  static const Color surface = Color(0xFF15181F);
  static const Color surfaceElevated = Color(0xFF28303E);
  static const Color secondaryButtonHover = Color(0x2EF3EFE6);
  static const Color toggleTrackOff = Color(0xFF333B4A);
  static const Color toggleBorderOff = Color(0x4DF3EFE6);

  static const double choiceChipWidth = 44.0;
  static const double choiceChipHeight = 40.0;
  static const double buttonHeightLarge = 56.0;
  static const double buttonHeightMedium = 44.0;
  static const double buttonHeightSmall = 40.0;
  static const double backButtonLeft = tableCornerClearance;
  static const double backButtonTop = spaceMd;
  static const double exitConfirmDialogMaxWidth = 460.0;
  static const double creditsDialogMaxWidth = 600.0;
  static const Color choiceChipFill = Color(0x9912161E);
  static const Color choiceChipBorder = Color(0x2EFFFFFF);

  static const Color ornamentPrimary = Color(0xB3E8A860);
  static const Color ornamentSecondary = Color(0x73E8A860);
  static const double focusMaxCardWidth = 240.0;
  static const double tableCornerClearance = 72.0;

  static const Color slotBarGlassFill = Color(0x14FFFFFF); // ~8% putih di atas blur
  static const Color slotBarTopFade = Color(0x52060D0B);
  static const double slotBarTopFadeHeight = 16.0;
  static const double slotCardHeight = 56.0;
  static const Color slotPocketFill = Color(0x9906090D);
  static const Color slotPocketBorder = Color(0x2EFFFFFF);
  static const Color slotNumberColor = Color(0x66F3EFE6);
  static const double gridCardSpacing = 20.0;
  static const double gridVerticalPadding = 16.0;
  static const double gridBottomFadeHeight = 36.0;
  static const double tableHeaderHeight = 60.0;
  static const double headerHeightFraction = 0.08;
  static const double headerHeightMin = 56.0;
  static const double headerHeightMax = 76.0;
  static const double meaningKeywordRadius = 20.0;
  static const double slotBarEstimatedHeight = 108.0;

  static double responsiveHeaderHeight(double viewportHeight) =>
      (viewportHeight * headerHeightFraction).clamp(
        headerHeightMin,
        headerHeightMax,
      );
  static const Color pickingHintColor = Color(0xE0F3EFE6);
  static const Color maskOpaque = Color(0xFFFFFFFF);
  static const Color keycapFill = Color(0x9912161E);
  static const Color keycapBorder = Color(0x38E8A860);
  static const Color inputFill = Color(0x990B0E14);
  static const Color inputBorder = Color(0x33F3EFE6);
  static const Color inputFocusedBorder = Color(0x99E8A860);

  static const Color textPrimary = Color(0xFFF3EFE6);
  static const Color textSecondary = Color(0xFFA7ADB5);
  static const Color textDisabled = Color(0xFF5D6470);

  static const double cardShadowDefaultMaxOpacity = 0.35;
  static const Color cardShadow = Color(0x59000000);
  static const Color cardShadowRestingColor = Color(0x3D000000);
  static const Color cardShadowElevatedColor = Color(0x4D000000);
  static const Color deckEdgeBottomFill = Color(0xFF0D0C17);
  static const Color deckEdgeTopFill = Color(0xFF211F33);
  static const Color deckEdgeLine = Color(0x40E8A860);
  static const Color silhouetteFill = Color(0x4007110F);
  static const Color silhouetteBorder = Color(0x33E8A860);
  static const Color error = Color(0xFFD96B6B);

  static const double cardRadius = 8.0;
  static const double buttonRadius = 12.0;
  static const double panelRadius = 16.0;

  static const double spaceXs = 4.0;
  static const double spaceSm = 8.0;
  static const double spaceMd = 16.0;
  static const double spaceLg = 24.0;
  static const double spaceXl = 32.0;
  static const double space2xl = 48.0;

  // Sumber cahaya konsisten dari atas-tengah: satu bayangan lembut ke bawah (maks <= 35%).
  static const List<BoxShadow> cardShadowResting = [
    BoxShadow(
      color: cardShadowRestingColor,
      blurRadius: 6,
      offset: Offset(0, 3),
    ),
  ];

  static const List<BoxShadow> cardShadowElevated = [
    BoxShadow(
      color: cardShadowElevatedColor,
      blurRadius: 12,
      offset: Offset(0, 7),
    ),
  ];

  static const List<BoxShadow> cardShadowHigh = [
    BoxShadow(
      color: cardShadow,
      blurRadius: 18,
      offset: Offset(0, 12),
    ),
  ];

  /// Menginterpolasi bayangan kartu berdasarkan ketinggian `0.0..1.0` dan batas opasitas.
  static List<BoxShadow> cardShadowsForElevation(
    double elevation, {
    double maxOpacity = cardShadowDefaultMaxOpacity,
  }) {
    final t = elevation.clamp(0.0, 1.0);
    final raw = t <= 0.5
        ? _lerpShadowList(cardShadowResting, cardShadowElevated, t * 2.0)
        : _lerpShadowList(
            cardShadowElevated,
            cardShadowHigh,
            (t - 0.5) * 2.0,
          );
    final cap = maxOpacity.clamp(0.0, 1.0);
    return [
      for (final s in raw)
        BoxShadow(
          color: s.color.a > cap ? s.color.withValues(alpha: cap) : s.color,
          blurRadius: s.blurRadius,
          spreadRadius: s.spreadRadius,
          offset: s.offset,
        ),
    ];
  }

  static List<BoxShadow> _lerpShadowList(
    List<BoxShadow> a,
    List<BoxShadow> b,
    double t,
  ) {
    return [
      for (var i = 0; i < a.length; i++)
        BoxShadow(
          color: Color.lerp(a[i].color, b[i].color, t)!,
          blurRadius: lerpDouble(a[i].blurRadius, b[i].blurRadius, t)!,
          offset: Offset.lerp(a[i].offset, b[i].offset, t)!,
        ),
    ];
  }

  static const List<BoxShadow> panelShadows = [
    BoxShadow(
      color: Color(0x80000000),
      blurRadius: 12,
      offset: Offset(0, 6),
    ),
    BoxShadow(
      color: Color(0x55000000),
      blurRadius: 32,
      offset: Offset(0, 16),
    ),
  ];

  static const List<BoxShadow> primaryButtonShadows = [
    BoxShadow(
      color: Color(0x77000000),
      blurRadius: 10,
      offset: Offset(0, 6),
    ),
    BoxShadow(
      color: accentGlow,
      blurRadius: 24,
      spreadRadius: -2,
      offset: Offset(0, 4),
    ),
  ];

  static const List<BoxShadow> slotOccupiedShadows = [
    BoxShadow(
      color: accentGlow,
      blurRadius: 14,
      spreadRadius: -1,
    ),
  ];

  static const TextStyle displayStyle = TextStyle(
    fontFamily: displayFont,
    fontSize: 56,
    fontWeight: FontWeight.w600,
    letterSpacing: 3.5,
    height: 1.1,
    color: textPrimary,
  );

  static const TextStyle titleStyle = TextStyle(
    fontFamily: displayFont,
    fontSize: 28,
    fontWeight: FontWeight.w600,
    letterSpacing: 2.2,
    color: textPrimary,
  );

  static const TextStyle headingStyle = TextStyle(
    fontFamily: displayFont,
    fontSize: 28,
    fontWeight: FontWeight.w600,
    letterSpacing: 2.0,
    color: textPrimary,
  );

  static const TextStyle labelStyle = TextStyle(
    fontFamily: bodyFont,
    fontSize: 14,
    fontWeight: FontWeight.w600,
    letterSpacing: 1.68, // ~0.12em
    color: textPrimary,
  );

  static const TextStyle bodyStyle = TextStyle(
    fontFamily: bodyFont,
    fontSize: 16,
    fontWeight: FontWeight.w400,
    height: 1.45,
    color: textPrimary,
  );

  static const TextStyle captionStyle = TextStyle(
    fontFamily: bodyFont,
    fontSize: 12,
    fontWeight: FontWeight.w400,
    height: 1.4,
    color: textSecondary,
  );

  static const double cardCaptionBlockHeight = 52.0;
  static const double cardCaptionOrientationGap = 2.0;

  static const TextStyle cardCaptionStyle = TextStyle(
    fontFamily: displayFont,
    fontSize: 12,
    fontWeight: FontWeight.w600,
    letterSpacing: 1.6,
    height: 1.25,
    color: textPrimary,
  );

  static const TextStyle cardCaptionReversedStyle = TextStyle(
    fontFamily: bodyFont,
    fontSize: 10.2,
    fontWeight: FontWeight.w600,
    letterSpacing: 1.0,
    height: 1.25,
    color: accent,
  );

  static const TextStyle primaryButtonTextStyle = TextStyle(
    fontFamily: displayFont,
    fontSize: 16,
    fontWeight: FontWeight.w600,
    letterSpacing: 2.0,
    color: cardBackBase,
  );

  static const TextStyle secondaryButtonTextStyle = TextStyle(
    fontFamily: bodyFont,
    fontSize: 16,
    fontWeight: FontWeight.w500,
    letterSpacing: 1.2,
    color: textPrimary,
  );

  static const TextStyle counterStyle = TextStyle(
    fontFamily: displayFont,
    fontSize: 16,
    fontWeight: FontWeight.w600,
    letterSpacing: 1.4,
    color: accent,
  );

  static const TextStyle pickingHintStyle = TextStyle(
    fontFamily: displayFont,
    fontSize: 14,
    fontWeight: FontWeight.w600,
    letterSpacing: 2.6,
    color: pickingHintColor,
  );

  static const TextStyle slotNumberStyle = TextStyle(
    fontFamily: displayFont,
    fontSize: 14,
    fontWeight: FontWeight.w600,
    color: slotNumberColor,
  );

  static const TextStyle keycapStyle = TextStyle(
    fontFamily: bodyFont,
    fontSize: 12,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.6,
    color: accent,
  );

  static const TextStyle questionBannerStyle = TextStyle(
    fontFamily: bodyFont,
    fontSize: 13,
    fontStyle: FontStyle.italic,
    fontWeight: FontWeight.w400,
    letterSpacing: 0.4,
    color: pickingHintColor,
  );

  static const TextStyle meaningIndicatorStyle = TextStyle(
    fontFamily: bodyFont,
    fontSize: 12,
    fontWeight: FontWeight.w600,
    letterSpacing: 1.6,
    color: accent,
  );

  static const TextStyle meaningReversedChipStyle = TextStyle(
    fontFamily: bodyFont,
    fontSize: 11,
    fontWeight: FontWeight.w600,
    letterSpacing: 1.2,
    color: accent,
  );

  static const TextStyle meaningTitleStyle = TextStyle(
    fontFamily: displayFont,
    fontSize: 30,
    fontWeight: FontWeight.w600,
    letterSpacing: 1.8,
    height: 1.15,
    color: textPrimary,
  );

  static const TextStyle meaningKeywordStyle = TextStyle(
    fontFamily: bodyFont,
    fontSize: 13,
    fontWeight: FontWeight.w500,
    letterSpacing: 0.4,
    color: accent,
  );

  static const TextStyle meaningBodyStyle = TextStyle(
    fontFamily: bodyFont,
    fontSize: 18,
    fontWeight: FontWeight.w400,
    height: 1.6,
    color: textPrimary,
  );

  static const TextStyle meaningFallbackStyle = TextStyle(
    fontFamily: bodyFont,
    fontSize: 16,
    fontWeight: FontWeight.w400,
    fontStyle: FontStyle.italic,
    height: 1.5,
    color: textSecondary,
  );

  static const TextStyle buttonTextStyle = TextStyle(
    fontFamily: bodyFont,
    fontSize: 14,
    fontWeight: FontWeight.w500,
    letterSpacing: 1.2,
    color: textPrimary,
  );

  static const TextStyle choiceChipTextStyle = TextStyle(
    fontFamily: bodyFont,
    fontSize: 14,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.8,
    color: textPrimary,
  );

  static const TextStyle creditsLabelStyle = TextStyle(
    fontFamily: bodyFont,
    fontSize: 11,
    fontWeight: FontWeight.w600,
    letterSpacing: 1.4,
    color: accent,
  );

  static const TextStyle creditsBodyStyle = TextStyle(
    fontFamily: bodyFont,
    fontSize: 14,
    fontWeight: FontWeight.w400,
    height: 1.45,
    color: textPrimary,
  );

  static const TextStyle creditsUrlStyle = TextStyle(
    fontFamily: bodyFont,
    fontSize: 14,
    fontWeight: FontWeight.w500,
    height: 1.4,
    color: textPrimary,
  );

  // Fallback jika `assets/table/table.webp` hilang: felt zamrud gelap + sorotan atas-tengah.
  static const BoxDecoration tableBackgroundDecoration = BoxDecoration(
    color: tableBase,
    gradient: RadialGradient(
      center: Alignment(0.0, -0.35),
      radius: 1.15,
      colors: [tableCenter, tableBase, tableEdge],
      stops: [0.0, 0.55, 1.0],
    ),
  );

  // Vignette hitam 55% di tepi untuk menjaga fokus ke area kartu.
  static const BoxDecoration vignetteDecoration = BoxDecoration(
    gradient: RadialGradient(
      center: Alignment(0.0, -0.15),
      radius: 1.05,
      colors: [Color(0x00000000), Color(0x33000000), vignetteEdge],
      stops: [0.42, 0.78, 1.0],
    ),
  );

  static ThemeData get darkTheme {
    final base = ThemeData.dark(useMaterial3: true);
    return base.copyWith(
      scaffoldBackgroundColor: tableBase,
      colorScheme: const ColorScheme.dark(
        primary: accent,
        onPrimary: cardBackBase,
        secondary: accent,
        onSecondary: cardBackBase,
        surface: surface,
        onSurface: textPrimary,
        error: error,
        onError: textPrimary,
      ),
      textTheme: base.textTheme
          .apply(fontFamily: bodyFont)
          .copyWith(
            displayLarge: displayStyle,
            headlineMedium: headingStyle,
            titleMedium: labelStyle,
            bodyMedium: bodyStyle,
            bodySmall: captionStyle,
          ),
      dividerColor: glassHighlight,
    );
  }
}
