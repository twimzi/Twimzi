import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';
import 'app_radius.dart';

class TwimziTheme {
  const TwimziTheme._();

  static final ThemeData darkTheme = _buildTheme(Brightness.dark);
  static final ThemeData lightTheme = _buildTheme(Brightness.dark);
  static ThemeData testTheme() => _buildTheme(Brightness.dark, useGoogleFonts: false);

  static ThemeData _buildTheme(Brightness brightness, {bool useGoogleFonts = true}) {
    final scheme = ColorScheme.fromSeed(
      seedColor: TwimziColors.primary,
      brightness: brightness,
      surface: TwimziColors.surface,
      primary: TwimziColors.primary,
      secondary: TwimziColors.cyan,
      error: TwimziColors.error,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: TwimziColors.background,
      canvasColor: TwimziColors.background,
      dividerColor: TwimziColors.divider,
      textTheme: (useGoogleFonts
          ? GoogleFonts.poppinsTextTheme(
              ThemeData(brightness: brightness).textTheme,
            )
          : ThemeData(brightness: brightness).textTheme).apply(
        bodyColor: TwimziColors.textPrimary,
        displayColor: TwimziColors.textPrimary,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: TwimziColors.background,
        foregroundColor: TwimziColors.textPrimary,
        elevation: 0,
        centerTitle: false,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: useGoogleFonts
            ? GoogleFonts.poppins(
                fontSize: 19,
                fontWeight: FontWeight.w600,
                color: TwimziColors.textPrimary,
              )
            : const TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w600,
                color: TwimziColors.textPrimary,
              ),
      ),
      cardTheme: CardThemeData(
        color: TwimziColors.card,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(TwimziRadius.lg),
          side: const BorderSide(color: TwimziColors.border),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: TwimziColors.surface,
        hintStyle: const TextStyle(color: TwimziColors.textHint),
        labelStyle: const TextStyle(color: TwimziColors.textSecondary),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(TwimziRadius.md),
          borderSide: const BorderSide(color: TwimziColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(TwimziRadius.md),
          borderSide: const BorderSide(color: TwimziColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(TwimziRadius.md),
          borderSide: const BorderSide(color: TwimziColors.cyan, width: 1.6),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 52),
          backgroundColor: TwimziColors.primary,
          foregroundColor: TwimziColors.background,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(TwimziRadius.md),
          ),
          textStyle: useGoogleFonts
              ? GoogleFonts.poppins(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                )
              : const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: TwimziColors.surface,
        indicatorColor: TwimziColors.primary.withValues(alpha: 0.2),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          return TextStyle(
            color: states.contains(WidgetState.selected)
                ? TwimziColors.cyan
                : TwimziColors.textSecondary,
            fontWeight: FontWeight.w600,
          );
        }),
      ),
      listTileTheme: const ListTileThemeData(
        iconColor: TwimziColors.cyan,
        textColor: TwimziColors.textPrimary,
      ),
      iconTheme: const IconThemeData(color: TwimziColors.cyan),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: TwimziColors.card,
        contentTextStyle: const TextStyle(color: TwimziColors.textPrimary),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}
