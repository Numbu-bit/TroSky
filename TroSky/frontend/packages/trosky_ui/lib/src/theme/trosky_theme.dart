import 'package:flutter/material.dart';

import '../icons/trosky_icons.dart';
import '../tokens/trosky_borders.dart';
import '../tokens/trosky_colors.dart';
import '../tokens/trosky_radii.dart';
import '../tokens/trosky_typography.dart';

/// Material 3 theme built from the TroSky tokens.
///
/// Screens style themselves with the tokens directly; the theme covers what
/// Material widgets pick up on their own. No colours are derived: every slot
/// is a token. Material's ripple is off, as the design has none; a pressed
/// or hovered row is lightly shaded instead (decision 84).
abstract final class TroskyTheme {
  static ThemeData light() {
    const scheme = ColorScheme(
      brightness: Brightness.light,
      primary: TroskyColors.green,
      onPrimary: TroskyColors.white,
      secondary: TroskyColors.amber,
      onSecondary: TroskyColors.ink,
      tertiary: TroskyColors.blue,
      onTertiary: TroskyColors.white,
      error: TroskyColors.red,
      onError: TroskyColors.white,
      surface: TroskyColors.surface,
      onSurface: TroskyColors.textPrimary,
      onSurfaceVariant: TroskyColors.textSecondary,
      outline: TroskyColors.border,
      outlineVariant: TroskyColors.border,
      // Material 3 tints raised surfaces (e.g. a scrolled app bar) with this
      // colour; the design has no such tint.
      surfaceTint: TroskyColors.transparent,
    );
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: TroskyColors.background,
      fontFamily: TroskyTypography.bodyFamily,
      package: 'trosky_ui',
      dividerColor: TroskyColors.border,
      splashFactory: NoSplash.splashFactory,
      splashColor: TroskyColors.transparent,
      highlightColor: TroskyColors.blackA05,
      hoverColor: TroskyColors.blackA04,
    );
    // Material 3 spaces its text styles out (e.g. 0.5 px for bodyLarge,
    // which a TextField types in). The designs are CSS, where letter
    // spacing is 0 unless a style says otherwise.
    return base.copyWith(
      textTheme: _noLetterSpacing(base.textTheme),
      primaryTextTheme: _noLetterSpacing(base.primaryTextTheme),
      appBarTheme: _appBar,
      actionIconTheme: ActionIconThemeData(
        // The arrow the auth and booking screens draw.
        backButtonIconBuilder: (_) => TroskyIcons.back(color: TroskyColors.ink),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: TroskyColors.green,
          textStyle: TroskyTypography.body14Bold,
          minimumSize: const Size(48, 48),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        // TroskyButton's outline look, without its fill: on the dark SOS
        // screen a white fill hid the white emergency numbers.
        style: OutlinedButton.styleFrom(
          foregroundColor: TroskyColors.textPrimary,
          textStyle: TroskyTypography.body14Medium,
          minimumSize: const Size(48, 48),
          side: const BorderSide(
            color: TroskyColors.border,
            width: TroskyBorders.w1p5,
          ),
          shape: _rounded(TroskyRadii.r14),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: TroskyColors.green,
        foregroundColor: TroskyColors.white,
        extendedTextStyle: TroskyTypography.heading15Bold,
        shape: _rounded(TroskyRadii.r16),
      ),
      snackBarTheme: SnackBarThemeData(
        // Not floating: that sits higher and covers "Reserve Seat".
        behavior: SnackBarBehavior.fixed,
        backgroundColor: TroskyColors.ink,
        contentTextStyle: TroskyTypography.body14Medium.copyWith(
          color: TroskyColors.white,
        ),
        actionTextColor: TroskyColors.amber,
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: TroskyColors.surface,
        modalBackgroundColor: TroskyColors.surface,
        dragHandleColor: TroskyColors.border,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(TroskyRadii.r24),
          ),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: TroskyColors.surface,
        shape: _rounded(TroskyRadii.r20),
        titleTextStyle: TroskyTypography.heading18Bold.copyWith(
          color: TroskyColors.textPrimary,
        ),
        contentTextStyle: TroskyTypography.body14Regular.copyWith(
          color: TroskyColors.textSecondary,
        ),
      ),
      inputDecorationTheme: InputDecorationThemeData(
        // Only the shape: the line's colours come from the scheme, and a
        // field that asks for no border still gets none.
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(TroskyRadii.r12),
        ),
      ),
      tabBarTheme: const TabBarThemeData(
        labelColor: TroskyColors.green,
        unselectedLabelColor: TroskyColors.textSecondary,
        labelStyle: TroskyTypography.body14Bold,
        unselectedLabelStyle: TroskyTypography.body14Medium,
        indicatorColor: TroskyColors.green,
        dividerColor: TroskyColors.border,
      ),
    );
  }

  /// The resting line of a field whose line was dark before decision 83
  /// (amounts, payout numbers, a typed ticket): the theme's own is pale.
  static final OutlineInputBorder darkFieldLine = OutlineInputBorder(
    borderRadius: BorderRadius.circular(TroskyRadii.r12),
    borderSide: const BorderSide(color: TroskyColors.textSecondary),
  );

  /// Screens without a drawn header: a white bar with the design's back
  /// arrow, 18 px title and a hairline under it.
  static final AppBarThemeData _appBar = AppBarThemeData(
    backgroundColor: TroskyColors.surface,
    foregroundColor: TroskyColors.ink,
    elevation: 0,
    scrolledUnderElevation: 0,
    centerTitle: false,
    titleTextStyle: TroskyTypography.heading18Bold.copyWith(
      color: TroskyColors.ink,
    ),
    shape: const Border(bottom: BorderSide(color: TroskyColors.border)),
  );

  static RoundedRectangleBorder _rounded(double radius) =>
      RoundedRectangleBorder(borderRadius: BorderRadius.circular(radius));

  static TextTheme _noLetterSpacing(TextTheme theme) => theme.copyWith(
    displayLarge: theme.displayLarge?.copyWith(letterSpacing: 0),
    displayMedium: theme.displayMedium?.copyWith(letterSpacing: 0),
    displaySmall: theme.displaySmall?.copyWith(letterSpacing: 0),
    headlineLarge: theme.headlineLarge?.copyWith(letterSpacing: 0),
    headlineMedium: theme.headlineMedium?.copyWith(letterSpacing: 0),
    headlineSmall: theme.headlineSmall?.copyWith(letterSpacing: 0),
    titleLarge: theme.titleLarge?.copyWith(letterSpacing: 0),
    titleMedium: theme.titleMedium?.copyWith(letterSpacing: 0),
    titleSmall: theme.titleSmall?.copyWith(letterSpacing: 0),
    bodyLarge: theme.bodyLarge?.copyWith(letterSpacing: 0),
    bodyMedium: theme.bodyMedium?.copyWith(letterSpacing: 0),
    bodySmall: theme.bodySmall?.copyWith(letterSpacing: 0),
    labelLarge: theme.labelLarge?.copyWith(letterSpacing: 0),
    labelMedium: theme.labelMedium?.copyWith(letterSpacing: 0),
    labelSmall: theme.labelSmall?.copyWith(letterSpacing: 0),
  );
}
