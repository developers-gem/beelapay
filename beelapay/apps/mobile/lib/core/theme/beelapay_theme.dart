import 'package:flutter/material.dart';

/// Mirrors packages/shared/src/design-tokens.js by hand. If the web token
/// values change, update these constants to match — see that file's header
/// comment for the cross-reference.
class BeelapayColors {
  BeelapayColors._();

  static const navy950 = Color(0xFF060B17);
  static const navy900 = Color(0xFF0B1324);
  static const navy800 = Color(0xFF121D33);
  static const navy700 = Color(0xFF1B2A47);
  static const navy600 = Color(0xFF263B63);

  static const emerald700 = Color(0xFF065F46);
  static const emerald600 = Color(0xFF047857);
  static const emerald500 = Color(0xFF10B981);
  static const emerald400 = Color(0xFF34D399);
  static const emerald100 = Color(0xFFD1FAE5);

  static const teal500 = Color(0xFF14B8A6);
  static const gold400 = Color(0xFFF2C94C); // accent for premium/verified moments only — used sparingly

  static const surface0 = Color(0xFFFFFFFF);
  static const surface50 = Color(0xFFF7F9FC);
  static const surface100 = Color(0xFFEEF2F8);
  static const surface200 = Color(0xFFE2E8F0);

  static const ink900 = Color(0xFF0F172A);
  static const ink700 = Color(0xFF334155);
  static const ink500 = Color(0xFF64748B);
  static const ink300 = Color(0xFFCBD5E1);
  static const ink100 = Color(0xFFF1F5F9);

  static const success = Color(0xFF10B981);
  static const warning = Color(0xFFD97706);
  static const danger = Color(0xFFDC2626);
  static const info = Color(0xFF2563EB);
}

/// Reusable gradients for the "premium" hero surfaces (balance card,
/// splash, onboarding) — used sparingly so they read as moments of
/// emphasis, not wallpaper.
class BeelapayGradients {
  BeelapayGradients._();

  static const heroDark = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [BeelapayColors.navy950, BeelapayColors.navy800, BeelapayColors.emerald700],
    stops: [0.0, 0.55, 1.0],
  );

  static const heroEmerald = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [BeelapayColors.emerald600, BeelapayColors.teal500],
  );
}

class BeelapaySpacing {
  BeelapaySpacing._();
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 16.0;
  static const lg = 24.0;
  static const xl = 32.0;
  static const xxl = 48.0;
}

class BeelapayRadii {
  BeelapayRadii._();
  static const sm = 10.0;
  static const md = 16.0;
  static const lg = 22.0;
  static const pill = 999.0;
}

class BeelapayTheme {
  BeelapayTheme._();

  static ThemeData light() {
    final base = ThemeData.light(useMaterial3: true);
    final textTheme = base.textTheme.copyWith(
      headlineLarge: base.textTheme.headlineLarge?.copyWith(fontWeight: FontWeight.w800, letterSpacing: -0.5),
      headlineMedium: base.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800, letterSpacing: -0.4),
      headlineSmall: base.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700, letterSpacing: -0.2),
      titleLarge: base.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
      titleMedium: base.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
      bodyLarge: base.textTheme.bodyLarge?.copyWith(height: 1.35),
      bodyMedium: base.textTheme.bodyMedium?.copyWith(height: 1.35, color: BeelapayColors.ink700),
      labelLarge: base.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700, letterSpacing: 0.2),
    );

    return base.copyWith(
      scaffoldBackgroundColor: BeelapayColors.surface50,
      textTheme: textTheme,
      colorScheme: base.colorScheme.copyWith(
        primary: BeelapayColors.emerald500,
        onPrimary: BeelapayColors.navy950,
        secondary: BeelapayColors.teal500,
        surface: BeelapayColors.surface0,
        error: BeelapayColors.danger,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: BeelapayColors.navy950,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700),
        iconTheme: IconThemeData(color: Colors.white),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: BeelapayColors.emerald500,
          foregroundColor: BeelapayColors.navy950,
          disabledBackgroundColor: BeelapayColors.ink300,
          disabledForegroundColor: BeelapayColors.ink500,
          minimumSize: const Size.fromHeight(52),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(BeelapayRadii.sm)),
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
          elevation: 0,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: BeelapayColors.navy900,
          side: const BorderSide(color: BeelapayColors.ink300),
          minimumSize: const Size.fromHeight(52),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(BeelapayRadii.sm)),
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: BeelapayColors.emerald600,
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: BeelapayColors.surface0,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(BeelapayRadii.sm),
          borderSide: const BorderSide(color: BeelapayColors.ink300),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(BeelapayRadii.sm),
          borderSide: const BorderSide(color: BeelapayColors.ink300),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(BeelapayRadii.sm),
          borderSide: const BorderSide(color: BeelapayColors.emerald500, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(BeelapayRadii.sm),
          borderSide: const BorderSide(color: BeelapayColors.danger),
        ),
      ),
      cardTheme: CardThemeData(
        color: BeelapayColors.surface0,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(BeelapayRadii.md),
          side: const BorderSide(color: BeelapayColors.surface200),
        ),
      ),
      dividerTheme: const DividerThemeData(color: BeelapayColors.surface200, thickness: 1),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: BeelapayColors.surface0,
        selectedItemColor: BeelapayColors.emerald600,
        unselectedItemColor: BeelapayColors.ink500,
        type: BottomNavigationBarType.fixed,
        elevation: 8,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: BeelapayColors.navy900,
        contentTextStyle: const TextStyle(color: Colors.white),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(BeelapayRadii.sm)),
      ),
    );
  }
}
