import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// ─────────────────────────────────────────────────────────────────────────
/// VAIDYA BRAND PALETTE — single source of truth
/// Every other color in the app (AppColors below, and buildVaidyaTheme())
/// derives from these values. Change a color here and it updates the
/// ENTIRE app — every screen, every gradient, every button.
/// ─────────────────────────────────────────────────────────────────────────
class VaidyaAppColors {
  static const Color deepTeal = Color(0xFF007A87); // primary
  static const Color emerald = Color(0xFF16C79A); // accent / secondary
  static const Color cyanAccent = Color(0xFF00B8D9); // secondary accent
  static const Color slateNavy = Color(0xFF0F2A33); // deep mesh-gradient anchor
  static const Color offWhite = Color(0xFFF7FAF9); // app background
  static const Color surfaceWhite = Color(0xFFFFFFFF); // card / surface
  static const Color textPrimary = Color(0xFF1B2B2E);
  static const Color textSecondary = Color(0xFF6B7C7E);
  static const Color error = Color(0xFFE45858);

  // Multi-stop mesh gradient for headers/hero sections — deep teal to
  // slate navy to emerald, giving depth instead of a flat two-color blend.
  static const LinearGradient meshGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [slateNavy, deepTeal, emerald],
    stops: [0.0, 0.55, 1.0],
  );
}

/// Central place for all Vaidya app colors, gradients, and text styles.
/// Every token here now resolves to VaidyaAppColors, so the whole app
/// (all screens, which reference AppColors.* rather than hardcoded hex)
/// automatically follows the teal/emerald brand palette.
class AppColors {
  // Old names kept so no screen file needs to change — only the values
  // they point to have been updated.
  static const Color primaryTeal = VaidyaAppColors.deepTeal;
  static const Color lightTeal = VaidyaAppColors.cyanAccent;
  static const Color paleTeal = Color(0xFFE3F3F1); // soft teal tint for icon backgrounds
  static const Color paleTeal2 = VaidyaAppColors.offWhite;
  static const Color cardBorder = Color(0xFFE1E8E7);
  static const Color darkText = VaidyaAppColors.textPrimary;
  static const Color mutedText = VaidyaAppColors.textSecondary;
  static const Color white = VaidyaAppColors.surfaceWhite;
  static const Color danger = VaidyaAppColors.error;

  static const LinearGradient backgroundGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [lightTeal, primaryTeal],
  );

  // Previously a separate "indigo" palette for the dashboard — now mapped
  // onto the same teal/emerald brand colors so every screen matches.
  static const Color indigoDark = VaidyaAppColors.deepTeal;
  static const Color indigoLight = VaidyaAppColors.emerald;
  static const Color ringGreen = VaidyaAppColors.emerald;
  static const Color ringBlue = VaidyaAppColors.cyanAccent;
  static const Color ringOrange = Color(0xFFFBBF6D); // kept as a warm accent for calories

  static const LinearGradient indigoGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [indigoDark, indigoLight],
  );
}

class AppTextStyles {
  static const String fontFamily = 'Poppins';

  static const TextStyle heading = TextStyle(
    fontFamily: fontFamily,
    fontSize: 22,
    fontWeight: FontWeight.w600,
    color: AppColors.darkText,
  );

  static const TextStyle subheading = TextStyle(
    fontFamily: fontFamily,
    fontSize: 15,
    fontWeight: FontWeight.w500,
    color: AppColors.darkText,
  );

  static const TextStyle body = TextStyle(
    fontFamily: fontFamily,
    fontSize: 13,
    fontWeight: FontWeight.w400,
    color: AppColors.darkText,
  );

  static const TextStyle muted = TextStyle(
    fontFamily: fontFamily,
    fontSize: 12,
    fontWeight: FontWeight.w400,
    color: AppColors.mutedText,
  );

  static const TextStyle button = TextStyle(
    fontFamily: fontFamily,
    fontSize: 15,
    fontWeight: FontWeight.w600,
    color: AppColors.white,
  );
}

/// Reusable rounded input field decoration used across Login, Signup, etc.
InputDecoration vaidyaInputDecoration(String hint, {Widget? prefixIcon}) {
  return InputDecoration(
    hintText: hint,
    hintStyle: AppTextStyles.muted,
    prefixIcon: prefixIcon,
    filled: true,
    fillColor: AppColors.white,
    contentPadding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: AppColors.cardBorder),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: AppColors.cardBorder),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: AppColors.primaryTeal, width: 1.5),
    ),
  );
}

/// ─────────────────────────────────────────────────────────────────────────
/// VAIDYA APP THEME
/// Central Material 3 ThemeData for the whole app — colors, typography,
/// card style, button style, and input style are all defined once here.
/// Any widget that reads from `Theme.of(context)` (instead of hardcoding
/// colors) will automatically follow this theme.
/// (VaidyaAppColors is defined at the top of this file.)
/// ─────────────────────────────────────────────────────────────────────────

ThemeData buildVaidyaTheme() {
  // Google Fonts text theme — Plus Jakarta Sans has a clean, modern,
  // slightly rounded feel that suits a friendly health app.
  final baseTextTheme = GoogleFonts.plusJakartaSansTextTheme();

  final colorScheme = ColorScheme.fromSeed(
    seedColor: VaidyaAppColors.deepTeal,
    brightness: Brightness.light,
    primary: VaidyaAppColors.deepTeal,
    secondary: VaidyaAppColors.emerald,
    tertiary: VaidyaAppColors.cyanAccent,
    surface: VaidyaAppColors.surfaceWhite,
    error: VaidyaAppColors.error,
  );

  return ThemeData(
    useMaterial3: true,
    colorScheme: colorScheme,
    scaffoldBackgroundColor: VaidyaAppColors.offWhite,

    // ── Typography ──────────────────────────────────────────────────────
    textTheme: baseTextTheme.copyWith(
      headlineSmall: baseTextTheme.headlineSmall?.copyWith(
        fontWeight: FontWeight.w700,
        color: VaidyaAppColors.textPrimary,
      ),
      titleLarge: baseTextTheme.titleLarge?.copyWith(
        fontWeight: FontWeight.w600,
        color: VaidyaAppColors.textPrimary,
      ),
      titleMedium: baseTextTheme.titleMedium?.copyWith(
        fontWeight: FontWeight.w600,
        color: VaidyaAppColors.textPrimary,
      ),
      bodyLarge: baseTextTheme.bodyLarge?.copyWith(
        color: VaidyaAppColors.textPrimary,
      ),
      bodyMedium: baseTextTheme.bodyMedium?.copyWith(
        color: VaidyaAppColors.textPrimary,
      ),
      bodySmall: baseTextTheme.bodySmall?.copyWith(
        color: VaidyaAppColors.textSecondary,
      ),
      labelLarge: baseTextTheme.labelLarge?.copyWith(
        fontWeight: FontWeight.w600,
      ),
    ),

    // ── AppBar ──────────────────────────────────────────────────────────
    appBarTheme: AppBarTheme(
      backgroundColor: VaidyaAppColors.offWhite,
      foregroundColor: VaidyaAppColors.textPrimary,
      elevation: 0,
      centerTitle: false,
      titleTextStyle: GoogleFonts.plusJakartaSans(
        fontSize: 18,
        fontWeight: FontWeight.w600,
        color: VaidyaAppColors.textPrimary,
      ),
    ),

    // ── Cards ───────────────────────────────────────────────────────────
    // Rounded corners + a soft, subtle shadow rather than a harsh default
    // Material elevation shadow.
    cardTheme: CardThemeData(
      color: VaidyaAppColors.surfaceWhite,
      elevation: 4,
      shadowColor: VaidyaAppColors.deepTeal.withOpacity(0.08),
      surfaceTintColor: Colors.transparent, // avoids M3's default color tint
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
    ),

    // ── Buttons ─────────────────────────────────────────────────────────
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: VaidyaAppColors.deepTeal,
        foregroundColor: Colors.white,
        elevation: 0,
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
        textStyle: GoogleFonts.plusJakartaSans(
          fontSize: 15,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: VaidyaAppColors.deepTeal,
        side: const BorderSide(color: VaidyaAppColors.deepTeal, width: 1.4),
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: VaidyaAppColors.deepTeal,
        textStyle: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600),
      ),
    ),

    // ── Inputs ──────────────────────────────────────────────────────────
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: VaidyaAppColors.surfaceWhite,
      contentPadding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
      hintStyle: GoogleFonts.plusJakartaSans(
        color: VaidyaAppColors.textSecondary,
        fontSize: 13,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: VaidyaAppColors.textSecondary.withOpacity(0.2)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: VaidyaAppColors.textSecondary.withOpacity(0.2)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: VaidyaAppColors.deepTeal, width: 1.6),
      ),
    ),

    // ── Chips (used for filters, tags) ─────────────────────────────────
    chipTheme: ChipThemeData(
      backgroundColor: VaidyaAppColors.deepTeal.withOpacity(0.08),
      labelStyle: GoogleFonts.plusJakartaSans(
        color: VaidyaAppColors.deepTeal,
        fontWeight: FontWeight.w500,
        fontSize: 12.5,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
    ),

    // ── Bottom navigation ───────────────────────────────────────────────
    bottomNavigationBarTheme: const BottomNavigationBarThemeData(
      backgroundColor: VaidyaAppColors.surfaceWhite,
      selectedItemColor: VaidyaAppColors.deepTeal,
      unselectedItemColor: VaidyaAppColors.textSecondary,
      type: BottomNavigationBarType.fixed,
      elevation: 8,
    ),

    // ── Divider ─────────────────────────────────────────────────────────
    dividerTheme: DividerThemeData(
      color: VaidyaAppColors.textSecondary.withOpacity(0.12),
      thickness: 1,
    ),
  );
}