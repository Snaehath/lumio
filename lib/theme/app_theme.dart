import 'package:flutter/material.dart';

abstract final class AppColors {
  static const scaffoldBackground = Color(0xFF09120F);
  static const surface = Color(0xFF111E1A);
  static const surfaceElevated = Color(0xFF162722);
  static const surfaceCard = Color(0xFF13221E);
  static const surfaceInput = Color(0xFF0E1A16);
  static const border = Color(0xFF1F352C);
  static const borderLight = Color(0xFF2C493D);

  static const accent = Color(0xFFFF5C00);
  static const accentLight = Color(0xFFFF7A29);
  static const accentSoft = Color(0xFF281C13);

  static const accentGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFFF7300), Color(0xFFFF4500)],
  );
  static const disabledGradient = LinearGradient(
    colors: [Color(0xFF8A3D00), Color(0xFF7A2900)],
  );

  static const amberBadgeBg = Color(0xFF352213);
  static const amberBadgeBorder = Color(0xFF784518);
  static const amberBadgeText = Color(0xFFFBAA52);

  static const textPrimary = Color(0xFFF1F5F2);
  static const textSecondary = Color(0xFF98AAA1);
  // Lightened from 0xFF5A6E64 so small helper text meets WCAG AA contrast.
  static const textMuted = Color(0xFF71857B);

  static const success = Color(0xFF34D399);
  static const warning = Color(0xFFFBBF24);
  static const danger = Color(0xFFFF7A7A);
  static const dangerSolid = Color(0xFFC93B2B);
  static const dangerSurface = Color(0xFF2E1512);
  static const dangerBorder = Color(0xFF6E281F);
}

ThemeData buildLumioTheme() {
  OutlineInputBorder outline(Color color, [double width = 1]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: BorderSide(color: color, width: width),
      );

  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    scaffoldBackgroundColor: AppColors.scaffoldBackground,
    colorScheme: const ColorScheme.dark(
      primary: AppColors.accent,
      secondary: AppColors.accentLight,
      surface: AppColors.surface,
      onPrimary: Colors.white,
      onSurface: AppColors.textPrimary,
      error: AppColors.danger,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.scaffoldBackground,
      foregroundColor: AppColors.textPrimary,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: true,
      titleTextStyle: TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w700,
        color: AppColors.textPrimary,
      ),
    ),
    actionIconTheme: ActionIconThemeData(
      backButtonIconBuilder: (_) =>
          const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.surfaceInput,
      hintStyle: const TextStyle(color: AppColors.textMuted, fontSize: 14),
      labelStyle: const TextStyle(color: AppColors.textSecondary),
      prefixIconColor: AppColors.textMuted,
      suffixIconColor: AppColors.textSecondary,
      contentPadding: const EdgeInsets.all(16),
      border: outline(AppColors.border),
      enabledBorder: outline(AppColors.border),
      disabledBorder: outline(AppColors.border),
      focusedBorder: outline(AppColors.accent, 1.5),
      errorBorder: outline(AppColors.dangerBorder),
      focusedErrorBorder: outline(AppColors.danger, 1.5),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.accent,
        foregroundColor: Colors.white,
        minimumSize: const Size(0, 44),
        shape: const StadiumBorder(),
        textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.accentLight,
        minimumSize: const Size(0, 48),
        side: const BorderSide(color: AppColors.borderLight),
        shape: const StadiumBorder(),
        textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: AppColors.textSecondary),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: AppColors.surfaceCard,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      titleTextStyle: const TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w700,
        color: AppColors.textPrimary,
      ),
      contentTextStyle: const TextStyle(
        fontSize: 14,
        height: 1.4,
        color: AppColors.textSecondary,
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppColors.surfaceElevated,
      contentTextStyle: const TextStyle(color: AppColors.textPrimary),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: AppColors.surface,
      showDragHandle: true,
      dragHandleColor: AppColors.borderLight,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
    ),
    dividerTheme: const DividerThemeData(color: AppColors.border, space: 1),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: AppColors.accent,
      linearTrackColor: AppColors.surfaceElevated,
    ),
  );
}
