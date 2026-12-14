import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';

/// All the colors of the app live here, so changing the look is easy.
class AppColors {
  static const primary = Color(0xFF1F3A5F); // deep ink blue
  static const primaryDark = Color(0xFF14273F);
  static const accent = Color(0xFFE76F51); // warm terracotta
  static const gold = Color(0xFFF4A261); // stars
  static const background = Color(0xFFFAF7F2); // paper cream
  static const surface = Colors.white;
  static const soft = Color(0xFFF1ECE3); // light beige for chips and boxes
  static const border = Color(0xFFE8E1D5);
  static const text = Color(0xFF1C1B1F);
  static const muted = Color(0xFF7A7468);
  static const success = Color(0xFF2A9D8F);
  static const danger = Color(0xFFD64545);

  /// Nice colors used for book placeholders, genre tiles and avatars.
  static const palette = [
    Color(0xFF1F3A5F),
    Color(0xFFE76F51),
    Color(0xFF2A9D8F),
    Color(0xFF8E5572),
    Color(0xFFE9A23B),
    Color(0xFF3D5A80),
    Color(0xFF6A994E),
    Color(0xFF9C6644),
  ];

  /// Always gives the same color for the same text (e.g. a book title).
  static Color pick(String text) {
    if (text.isEmpty) return palette.first;
    final sum = text.codeUnits.fold<int>(0, (a, b) => a + b);
    return palette[sum % palette.length];
  }
}

class AppTheme {
  /// Serif font for headings – gives the "book" feeling.
  static TextStyle heading(
    double size, {
    Color color = AppColors.text,
    FontWeight weight = FontWeight.w700,
  }) {
    return GoogleFonts.playfairDisplay(
      fontSize: size,
      fontWeight: weight,
      color: color,
      height: 1.2,
    );
  }

  /// Clean sans-serif font for normal text.
  static TextStyle body(
    double size, {
    Color color = AppColors.text,
    FontWeight weight = FontWeight.w400,
  }) {
    return GoogleFonts.dmSans(fontSize: size, fontWeight: weight, color: color);
  }

  static ThemeData get light {
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.primary,
        primary: AppColors.primary,
        secondary: AppColors.accent,
        surface: AppColors.surface,
        error: AppColors.danger,
      ),
    );

    final textTheme = GoogleFonts.dmSansTextTheme(base.textTheme)
        .apply(bodyColor: AppColors.text, displayColor: AppColors.text);

    final fieldBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: AppColors.border),
    );

    return base.copyWith(
      scaffoldBackgroundColor: AppColors.background,
      textTheme: textTheme,
      dividerColor: AppColors.border,
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.text,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: heading(22),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
        hintStyle: const TextStyle(color: AppColors.muted),
        labelStyle: const TextStyle(color: AppColors.muted),
        border: fieldBorder,
        enabledBorder: fieldBorder,
        focusedBorder: fieldBorder.copyWith(
          borderSide: const BorderSide(color: AppColors.primary, width: 1.6),
        ),
        errorBorder: fieldBorder.copyWith(
          borderSide: const BorderSide(color: AppColors.danger),
        ),
        focusedErrorBorder: fieldBorder.copyWith(
          borderSide: const BorderSide(color: AppColors.danger, width: 1.6),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(54),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: GoogleFonts.dmSans(
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.primary,
          minimumSize: const Size.fromHeight(54),
          side: const BorderSide(color: AppColors.border, width: 1.4),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: GoogleFonts.dmSans(
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.primary,
          textStyle: GoogleFonts.dmSans(fontWeight: FontWeight.w700),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.primaryDark,
        contentTextStyle: GoogleFonts.dmSans(color: Colors.white),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}
