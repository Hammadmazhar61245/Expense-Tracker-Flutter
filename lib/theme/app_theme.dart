import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

/// Quiet Luxury + Soft Lavender design tokens supporting both Dark & Light modes:
/// Deep Slate (#0D1117), Charcoal (#161B24), Soft Lavender (#C4B5FD),
/// Warm Champagne (#E5C07B), and Pearl Ivory (#FAF9FC).
class AppColors {
  AppColors._();

  // Dark editorial surfaces
  static const Color navyDark = Color(0xFF0D1117);
  static const Color navyMid = Color(0xFF161B24);
  static const Color navyLight = Color(0xFF1F2633);
  static const Color darkBorder = Color(0x18FFFFFF);

  // Primary Soft Lavender accent
  static const Color mint = Color(0xFFC4B5FD);
  static const Color mintDark = Color(0xFF6D4CCF);
  static const Color mintSoft = Color(0x26C4B5FD);
  static const Color mintSoftLight = Color(0xFFF3EFFF);

  // Warm Champagne secondary accent
  static const Color champagne = Color(0xFFE5C07B);
  static const Color champagneSoft = Color(0x24E5C07B);

  // Light editorial surfaces
  static const Color lightBg = Color(0xFFFAF9FC);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightElevated = Color(0xFFF2EFFA);
  static const Color lightBorder = Color(0xFFEAE7F2);
  static const Color lightText = Color(0xFF11131A);
  static const Color lightMuted = Color(0xFF64687A);
  static const Color lightSubtle = Color(0xFF8F93A6);

  // Dark defaults
  static const Color background = navyDark;
  static const Color surface = navyMid;
  static const Color border = darkBorder;
  static const Color inputFill = navyMid;

  static const Color textPrimary = Color(0xFFF3F4F8);
  static const Color textSecondary = Color(0xFF9399AD);
  static const Color textMuted = Color(0xFF646A7D);

  // Coin mascot champagne-gold
  static const Color coinGold = Color(0xFFE5C07B);
  static const Color coinGoldLight = Color(0xFFF6E3B4);
  static const Color coinGoldDark = Color(0xFFC2984D);

  // Semantic
  static const Color danger = Color(0xFFDC4C64);
  static const Color dangerSoft = Color(0x26DC4C64);
  static const Color warning = Color(0xFFE5C07B);

  // Harmonized Quiet Luxury category colors
  static const Color catFood = Color(0xFFA78BFA);
  static const Color catFoodBg = Color(0x24A78BFA);

  static const Color catTravel = Color(0xFFD4A853);
  static const Color catTravelBg = Color(0x24D4A853);

  static const Color catBills = Color(0xFF6A8EC7);
  static const Color catBillsBg = Color(0x246A8EC7);

  static const Color catShopping = Color(0xFFD67E96);
  static const Color catShoppingBg = Color(0x24D67E96);

  static const LinearGradient heroGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF1A2030), Color(0xFF121722), Color(0xFF0E121B)],
  );
}

/// Adaptive theme helpers so every screen looks crisp in both Light & Dark mode.
extension AppThemeX on BuildContext {
  bool get isDark => Theme.of(this).brightness == Brightness.dark;

  Color get bg => isDark ? AppColors.navyDark : AppColors.lightBg;
  Color get surface => isDark ? AppColors.navyMid : AppColors.lightSurface;
  Color get surfaceElevated =>
      isDark ? AppColors.navyLight : AppColors.lightElevated;
  Color get borderColor => isDark ? AppColors.darkBorder : AppColors.lightBorder;
  Color get dividerColor => isDark
      ? Colors.white.withValues(alpha: 0.06)
      : const Color(0xFFECE9F4);

  Color get textPrimary => isDark ? AppColors.textPrimary : AppColors.lightText;
  Color get textSecondary =>
      isDark ? AppColors.textSecondary : AppColors.lightMuted;
  Color get textMuted => isDark ? AppColors.textMuted : AppColors.lightSubtle;

  Color get accent => isDark ? AppColors.mint : AppColors.mintDark;
  Color get accentSoft =>
      isDark ? AppColors.mintSoft : AppColors.mintSoftLight;
}

class AppTheme {
  AppTheme._();

  static ThemeData get darkTheme {
    final baseText = GoogleFonts.plusJakartaSansTextTheme(
      ThemeData.dark().textTheme,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: AppColors.navyDark,
      colorScheme: const ColorScheme.dark(
        primary: AppColors.mint,
        onPrimary: AppColors.navyDark,
        secondary: AppColors.champagne,
        onSecondary: AppColors.navyDark,
        surface: AppColors.navyMid,
        onSurface: AppColors.textPrimary,
        error: AppColors.danger,
      ),
      textTheme: _buildTextTheme(baseText, AppColors.textPrimary, AppColors.textSecondary),
      inputDecorationTheme: _buildInputTheme(
        fill: AppColors.navyMid,
        border: AppColors.darkBorder,
        focused: AppColors.mint,
        hint: AppColors.textMuted,
      ),
      elevatedButtonTheme: _buildButtonTheme(),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return AppColors.navyDark;
          return AppColors.textSecondary;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return AppColors.mint;
          return AppColors.navyLight;
        }),
        trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.navyMid,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: AppColors.darkBorder),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.navyLight,
        contentTextStyle: GoogleFonts.plusJakartaSans(
          color: AppColors.textPrimary,
          fontSize: 12.5,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  static ThemeData get lightTheme {
    final baseText = GoogleFonts.plusJakartaSansTextTheme(
      ThemeData.light().textTheme,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: AppColors.lightBg,
      colorScheme: const ColorScheme.light(
        primary: AppColors.navyDark,
        onPrimary: Colors.white,
        secondary: AppColors.mintDark,
        onSecondary: Colors.white,
        surface: AppColors.lightSurface,
        onSurface: AppColors.lightText,
        error: AppColors.danger,
      ),
      textTheme: _buildTextTheme(baseText, AppColors.lightText, AppColors.lightMuted),
      inputDecorationTheme: _buildInputTheme(
        fill: AppColors.lightSurface,
        border: AppColors.lightBorder,
        focused: AppColors.mintDark,
        hint: AppColors.lightSubtle,
      ),
      elevatedButtonTheme: _buildButtonTheme(),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.all(Colors.white),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return AppColors.mintDark;
          return const Color(0xFFD5D2E0);
        }),
        trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.lightSurface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: AppColors.lightBorder),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.navyDark,
        contentTextStyle: GoogleFonts.plusJakartaSans(
          color: Colors.white,
          fontSize: 12.5,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  static TextTheme _buildTextTheme(
    TextTheme base,
    Color primary,
    Color secondary,
  ) {
    return base.copyWith(
      headlineMedium: base.headlineMedium?.copyWith(
        color: primary,
        fontSize: 19,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.4,
      ),
      titleLarge: base.titleLarge?.copyWith(
        color: primary,
        fontSize: 17,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.3,
      ),
      titleMedium: base.titleMedium?.copyWith(
        color: primary,
        fontSize: 14,
        fontWeight: FontWeight.w600,
      ),
      bodyLarge: base.bodyLarge?.copyWith(color: primary, fontSize: 13.5),
      bodyMedium: base.bodyMedium?.copyWith(color: secondary, fontSize: 12.5),
      bodySmall: base.bodySmall?.copyWith(color: secondary, fontSize: 11.5),
    );
  }

  static InputDecorationTheme _buildInputTheme({
    required Color fill,
    required Color border,
    required Color focused,
    required Color hint,
  }) {
    return InputDecorationTheme(
      filled: true,
      fillColor: fill,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      hintStyle: GoogleFonts.plusJakartaSans(color: hint, fontSize: 13),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: BorderSide(color: border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: BorderSide(color: border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: BorderSide(color: focused, width: 1.4),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: const BorderSide(color: AppColors.danger),
      ),
    );
  }

  static ElevatedButtonThemeData _buildButtonTheme() {
    return ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.mint,
        foregroundColor: AppColors.navyDark,
        elevation: 0,
        minimumSize: const Size(double.infinity, 48),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(13),
        ),
        textStyle: GoogleFonts.plusJakartaSans(
          fontSize: 13.5,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.1,
        ),
      ),
    );
  }
}
