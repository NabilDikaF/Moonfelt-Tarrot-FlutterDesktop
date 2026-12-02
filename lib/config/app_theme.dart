import 'package:material_ui/material_ui.dart';

/// Token visual dan tema gelap terpusat untuk Arcana Table.
/// Semua warna, tipografi, radius, dan jarak harus diambil dari kelas ini.
abstract final class AppTheme {
  static const Color cardBackBase = Color(0xFF14121F);
  static const Color tableCenter = Color(0xFF1F1C2E);
  static const Color tableEdge = Color(0xFF100E1A);
  static const Color surface = Color(0xFF1B1829);
  static const Color surfaceElevated = Color(0xFF252138);
  static const Color accent = Color(0xFFE8A860);
  static const Color accentMuted = Color(0x66E8A860);
  static const Color textPrimary = Color(0xFFF3EFE6);
  static const Color textSecondary = Color(0xFFA7A1B5);
  static const Color textDisabled = Color(0xFF635E73);
  static const Color cardShadow = Color(0x88000000);
  static const Color silhouetteFill = Color(0x3314121F);
  static const Color silhouetteBorder = Color(0x44E8A860);
  static const Color error = Color(0xFFD96B6B);

  static const double cardRadius = 10.0;
  static const double buttonRadius = 10.0;
  static const double panelRadius = 12.0;

  static const double spaceXs = 4.0;
  static const double spaceSm = 8.0;
  static const double spaceMd = 16.0;
  static const double spaceLg = 24.0;
  static const double spaceXl = 32.0;

  static const TextStyle titleStyle = TextStyle(
    fontSize: 36,
    fontWeight: FontWeight.w600,
    letterSpacing: 4.0,
    color: textPrimary,
  );

  static const TextStyle headingStyle = TextStyle(
    fontSize: 22,
    fontWeight: FontWeight.w600,
    letterSpacing: 1.2,
    color: textPrimary,
  );

  static const TextStyle bodyStyle = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w400,
    color: textPrimary,
  );

  static const TextStyle captionStyle = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w400,
    color: textSecondary,
  );

  static const TextStyle cardCaptionStyle = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w500,
    letterSpacing: 1.4,
    color: textPrimary,
  );

  static const TextStyle counterStyle = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w600,
    letterSpacing: 1.0,
    color: accent,
  );

  static const TextStyle buttonTextStyle = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w500,
    letterSpacing: 1.2,
    color: textPrimary,
  );

  // Gradasi meja sedikit lebih terang dari punggung kartu (#14121F)
  // supaya tumpukan dan tepi kartu tetap terbaca jelas.
  static const BoxDecoration tableBackgroundDecoration = BoxDecoration(
    gradient: RadialGradient(
      center: Alignment.center,
      radius: 1.1,
      colors: [tableCenter, tableEdge],
    ),
  );

  static ThemeData get darkTheme {
    final base = ThemeData.dark(useMaterial3: true);
    return base.copyWith(
      scaffoldBackgroundColor: tableEdge,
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
      textTheme: base.textTheme.copyWith(
        headlineMedium: headingStyle,
        bodyMedium: bodyStyle,
        bodySmall: captionStyle,
      ),
      dividerColor: accentMuted,
    );
  }
}
