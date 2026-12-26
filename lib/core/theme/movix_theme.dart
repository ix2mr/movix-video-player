import 'package:flutter/material.dart';

class MovixColors {
  MovixColors._();

  // Deep Cinema Obsidian Palette
  static const Color background = Color(0xFF080A0F);
  static const Color surface = Color(0xFF111520);
  static const Color surfaceElevated = Color(0xFF1A2030);
  static const Color surfaceHighlight = Color(0xFF232B3E);

  // Signature MOVIX Luminous Accent Gradient
  static const Color accentCrimson = Color(0xFFFF3B5C);
  static const Color accentAmber = Color(0xFFFFB84D);
  static const Color accentGlow = Color(0x33FF3B5C);

  // Text
  static const Color textPrimary = Color(0xFFF5F7FA);
  static const Color textSecondary = Color(0xFF9BA5B7);
  static const Color textMuted = Color(0xFF636E82);

  // Semantic
  static const Color success = Color(0xFF2ED573);
  static const Color warning = Color(0xFFFFB84D);
  static const Color error = Color(0xFFFF4757);
  static const Color info = Color(0xFF38BDF8);

  static const LinearGradient brandGradient = LinearGradient(
    colors: [accentCrimson, accentAmber],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient heroScrim = LinearGradient(
    colors: [
      Colors.transparent,
      Color(0x99080A0F),
      Color(0xF5080A0F),
    ],
    stops: [0.0, 0.55, 1.0],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );
}

class MovixTheme {
  MovixTheme._();

  static ThemeData darkTheme({String? fontFamily}) {
    final base = ThemeData.dark(useMaterial3: true);
    return base.copyWith(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: MovixColors.background,
      primaryColor: MovixColors.accentCrimson,
      colorScheme: const ColorScheme.dark(
        primary: MovixColors.accentCrimson,
        secondary: MovixColors.accentAmber,
        surface: MovixColors.surface,
        error: MovixColors.error,
        onPrimary: Colors.white,
        onSecondary: Color(0xFF080A0F),
        onSurface: MovixColors.textPrimary,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: MovixColors.textPrimary,
          fontSize: 20,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.2,
        ),
        iconTheme: IconThemeData(color: MovixColors.textPrimary),
      ),
      cardTheme: CardThemeData(
        color: MovixColors.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: Color(0x14FFFFFF), width: 1),
        ),
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: MovixColors.surface,
        selectedItemColor: MovixColors.accentCrimson,
        unselectedItemColor: MovixColors.textMuted,
        type: BottomNavigationBarType.fixed,
        elevation: 0,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: MovixColors.surface.withValues(alpha: 0.96),
        indicatorColor: MovixColors.accentCrimson.withValues(alpha: 0.18),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const TextStyle(
              color: MovixColors.accentCrimson,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            );
          }
          return const TextStyle(
            color: MovixColors.textMuted,
            fontSize: 11,
            fontWeight: FontWeight.w500,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const IconThemeData(color: MovixColors.accentCrimson, size: 22);
          }
          return const IconThemeData(color: MovixColors.textSecondary, size: 22);
        }),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: MovixColors.surface,
        modalBackgroundColor: MovixColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: MovixColors.surfaceElevated,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: MovixColors.accentCrimson,
        inactiveTrackColor: Colors.white24,
        thumbColor: MovixColors.accentAmber,
        overlayColor: MovixColors.accentCrimson.withValues(alpha: 0.2),
        trackHeight: 3.5,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: MovixColors.surfaceElevated,
        contentTextStyle: const TextStyle(color: MovixColors.textPrimary),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: MovixColors.surfaceElevated,
        selectedColor: MovixColors.accentCrimson.withValues(alpha: 0.22),
        labelStyle: const TextStyle(color: MovixColors.textPrimary, fontSize: 12),
        side: const BorderSide(color: Color(0x18FFFFFF)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      dividerColor: const Color(0x14FFFFFF),
      textTheme: base.textTheme.apply(
        fontFamily: fontFamily,
        bodyColor: MovixColors.textPrimary,
        displayColor: MovixColors.textPrimary,
      ),
    );
  }
}
