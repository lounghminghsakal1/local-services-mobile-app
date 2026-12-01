import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// HomeServe palette: Iris (trust), Coral (attention), Mint (good news) on Ink + Mist.
/// See the "Design language" board in the redesign canvas.
abstract final class AppColors {
  // Three main colours
  static const iris = Color(0xFF4F3FE0);
  static const irisDark = Color(0xFF3A2DB8);
  static const irisDeep = Color(0xFF2E2785);
  static const irisTint = Color(0xFFEEEBFF);
  static const irisWash = Color(0xFFF4F2FF);

  static const coral = Color(0xFFFF7A59);
  static const coralText = Color(0xFFB4401F); // coral for text on white (AA)
  static const coralDeep = Color(0xFF8A3A22);
  static const coralTint = Color(0xFFFFEEE8);
  static const coralLine = Color(0xFFF3C6B8);

  static const mint = Color(0xFF0FA37A);
  static const mintText = Color(0xFF04704F);
  static const mintTint = Color(0xFFE4F6EF);
  static const mintGlow = Color(0xFF5EE3B5);

  // Neutrals
  static const ink = Color(0xFF17153A);
  static const inkSoft = Color(0xFF3A3857);
  static const muted = Color(0xFF5E5B78);
  static const faint = Color(0xFF8C89A6);
  static const line = Color(0xFFE6E4F0);
  static const lineStrong = Color(0xFFD5D2E6);
  static const mist = Color(0xFFF7F6FB);
  static const fog = Color(0xFFECEAF4); // segmented control track
  static const chip = Color(0xFFF2F1F7);
  static const neutralTint = Color(0xFFEFEEF4);
  static const white = Colors.white;
  static const mapGround = Color(0xFFE9ECEA);

  // Old names, kept so every screen maps onto the new palette.
  static const primary = iris;
  static const primaryDark = iris;
  static const accent = coral;
  static const success = mint;
  static const danger = coralText;
  static const info = iris;
  static const warning = coral;
  static const surfaceLight = mist;
}

abstract final class AppSpacing {
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 12.0;
  static const lg = 16.0;
  static const xl = 24.0;
  static const xxl = 32.0;
  static const page = EdgeInsets.symmetric(horizontal: 20);
}

abstract final class AppRadius {
  static const sm = 12.0;
  static const md = 14.0;
  static const lg = 20.0;
  static const xl = 28.0;
}

abstract final class AppTheme {
  static ThemeData light() {
    final scheme = ColorScheme.fromSeed(seedColor: AppColors.iris, brightness: Brightness.light).copyWith(
      primary: AppColors.iris,
      onPrimary: Colors.white,
      secondary: AppColors.coral,
      onSecondary: AppColors.ink,
      tertiary: AppColors.mint,
      error: AppColors.coralText,
      surface: AppColors.mist,
      onSurface: AppColors.ink,
      onSurfaceVariant: AppColors.muted,
      surfaceContainerLowest: Colors.white,
      surfaceContainerLow: Colors.white,
      surfaceContainer: AppColors.chip,
      outline: AppColors.lineStrong,
      outlineVariant: AppColors.line,
    );

    // Figtree: round, friendly and very readable at small sizes.
    final base = GoogleFonts.figtreeTextTheme(ThemeData(brightness: Brightness.light).textTheme)
        .apply(bodyColor: AppColors.ink, displayColor: AppColors.ink);

    final text = base.copyWith(
      headlineLarge: base.headlineLarge?.copyWith(fontSize: 32, fontWeight: FontWeight.w800, letterSpacing: -0.6),
      headlineMedium: base.headlineMedium?.copyWith(fontSize: 28, fontWeight: FontWeight.w800, letterSpacing: -0.5),
      headlineSmall: base.headlineSmall?.copyWith(fontSize: 24, fontWeight: FontWeight.w800, letterSpacing: -0.4),
      titleLarge: base.titleLarge?.copyWith(fontSize: 20, fontWeight: FontWeight.w800, letterSpacing: -0.2),
      titleMedium: base.titleMedium?.copyWith(fontSize: 16, fontWeight: FontWeight.w700),
      titleSmall: base.titleSmall?.copyWith(fontSize: 15, fontWeight: FontWeight.w700),
      bodyLarge: base.bodyLarge?.copyWith(fontSize: 15, fontWeight: FontWeight.w500, height: 1.5),
      bodyMedium: base.bodyMedium?.copyWith(fontSize: 14, fontWeight: FontWeight.w500, height: 1.45),
      bodySmall: base.bodySmall?.copyWith(fontSize: 13, fontWeight: FontWeight.w500, color: AppColors.muted),
      labelLarge: base.labelLarge?.copyWith(fontSize: 15, fontWeight: FontWeight.w700),
      labelMedium: base.labelMedium?.copyWith(fontSize: 13, fontWeight: FontWeight.w700),
      labelSmall: base.labelSmall?.copyWith(fontSize: 12, fontWeight: FontWeight.w600, letterSpacing: 0.2),
    );

    OutlineInputBorder border(Color c, [double w = 1.5]) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadius.md),
      borderSide: BorderSide(color: c, width: w),
    );
    final buttonShape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.md));
    const buttonSize = Size(64, 54);

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: AppColors.mist,
      textTheme: text,
      fontFamily: text.bodyMedium?.fontFamily,
      splashFactory: InkSparkle.splashFactory,
      // Smooth, platform-feel page changes (Android: fade forward + predictive back; iOS: swipe back).
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        },
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.mist,
        foregroundColor: AppColors.ink,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: text.titleLarge,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: buttonSize,
          shape: buttonShape,
          backgroundColor: AppColors.iris,
          foregroundColor: Colors.white,
          disabledBackgroundColor: AppColors.lineStrong,
          disabledForegroundColor: AppColors.muted,
          textStyle: text.labelLarge?.copyWith(fontSize: 16),
          padding: const EdgeInsets.symmetric(horizontal: 20),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: buttonSize,
          shape: buttonShape,
          foregroundColor: AppColors.ink,
          backgroundColor: Colors.white,
          side: const BorderSide(color: AppColors.line, width: 1.5),
          textStyle: text.labelLarge,
          padding: const EdgeInsets.symmetric(horizontal: 20),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.iris,
          textStyle: text.labelLarge,
          minimumSize: const Size(44, 44),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 17),
        border: border(AppColors.line),
        enabledBorder: border(AppColors.line),
        focusedBorder: border(AppColors.iris),
        errorBorder: border(AppColors.coralText),
        focusedErrorBorder: border(AppColors.coralText),
        hintStyle: text.bodyLarge?.copyWith(color: AppColors.faint),
        labelStyle: text.bodyMedium?.copyWith(color: AppColors.muted),
        errorStyle: text.bodySmall?.copyWith(color: AppColors.coralText, fontWeight: FontWeight.w600),
        errorMaxLines: 3,
        prefixIconColor: AppColors.muted,
        suffixIconColor: AppColors.muted,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.ink,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.md)),
        contentTextStyle: text.bodyMedium?.copyWith(color: Colors.white, fontWeight: FontWeight.w600),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        titleTextStyle: text.titleLarge,
        contentTextStyle: text.bodyMedium?.copyWith(color: AppColors.muted),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl))),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: const WidgetStatePropertyAll(Colors.white),
        trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? AppColors.mint : AppColors.lineStrong,
        ),
        trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
      ),
      dividerTheme: const DividerThemeData(color: AppColors.line, thickness: 1, space: 1),
      progressIndicatorTheme: const ProgressIndicatorThemeData(color: AppColors.iris),
      popupMenuTheme: PopupMenuThemeData(
        color: Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.md)),
        textStyle: text.bodyMedium,
      ),
    );
  }
}
