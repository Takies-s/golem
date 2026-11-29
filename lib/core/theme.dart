import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Backgrounds stay pure white or pure black. A single restrained violet is
/// used for live controls and small accents, in the spirit of Proton Lumo.
@immutable
class GolemPalette extends ThemeExtension<GolemPalette> {
  const GolemPalette({
    required this.bg,
    required this.fg,
    required this.muted,
    required this.faint,
    required this.line,
    required this.fill,
    required this.fillStrong,
    required this.accent,
  });

  final Color bg;
  final Color fg;
  final Color muted;
  final Color faint;
  final Color line;
  final Color fill;
  final Color fillStrong;
  final Color accent;

  static const light = GolemPalette(
    bg: Color(0xFFFFFFFF),
    fg: Color(0xFF000000),
    muted: Color(0xFF6B6B6B),
    faint: Color(0xFF9A9A9A),
    line: Color(0xFFE7E7E7),
    fill: Color(0xFFF5F5F5),
    fillStrong: Color(0xFFECECEC),
    accent: Color(0xFF6D5EF8),
  );

  static const dark = GolemPalette(
    bg: Color(0xFF000000),
    fg: Color(0xFFFFFFFF),
    muted: Color(0xFFA2A2A2),
    faint: Color(0xFF6F6F6F),
    line: Color(0xFF242424),
    fill: Color(0xFF121212),
    fillStrong: Color(0xFF1D1D1D),
    accent: Color(0xFFA99BFF),
  );

  static GolemPalette of(BuildContext context) =>
      Theme.of(context).extension<GolemPalette>() ?? light;

  @override
  GolemPalette copyWith({
    Color? bg,
    Color? fg,
    Color? muted,
    Color? faint,
    Color? line,
    Color? fill,
    Color? fillStrong,
    Color? accent,
  }) {
    return GolemPalette(
      bg: bg ?? this.bg,
      fg: fg ?? this.fg,
      muted: muted ?? this.muted,
      faint: faint ?? this.faint,
      line: line ?? this.line,
      fill: fill ?? this.fill,
      fillStrong: fillStrong ?? this.fillStrong,
      accent: accent ?? this.accent,
    );
  }

  @override
  GolemPalette lerp(GolemPalette? other, double t) {
    if (other == null) return this;
    return GolemPalette(
      bg: Color.lerp(bg, other.bg, t)!,
      fg: Color.lerp(fg, other.fg, t)!,
      muted: Color.lerp(muted, other.muted, t)!,
      faint: Color.lerp(faint, other.faint, t)!,
      line: Color.lerp(line, other.line, t)!,
      fill: Color.lerp(fill, other.fill, t)!,
      fillStrong: Color.lerp(fillStrong, other.fillStrong, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
    );
  }
}

abstract final class GolemType {
  static const serif = 'InstrumentSerif';
  static const sans = 'InstrumentSans';

  static const display = TextStyle(
    fontFamily: serif,
    fontSize: 46,
    height: 1.02,
    letterSpacing: -0.8,
    fontWeight: FontWeight.w400,
  );

  static const headline = TextStyle(
    fontFamily: serif,
    fontSize: 34,
    height: 1.05,
    letterSpacing: -0.5,
    fontWeight: FontWeight.w400,
  );

  static const wordmark = TextStyle(
    fontFamily: serif,
    fontSize: 29,
    height: 1,
    letterSpacing: -0.6,
    fontWeight: FontWeight.w400,
  );

  static const titleMedium = TextStyle(
    fontSize: 16.5,
    height: 1.25,
    letterSpacing: -0.2,
    fontWeight: FontWeight.w600,
  );

  static const label = TextStyle(
    fontSize: 10.5,
    height: 1.2,
    letterSpacing: 1.35,
    fontWeight: FontWeight.w600,
  );

  static const body = TextStyle(
    fontSize: 16,
    height: 1.55,
    letterSpacing: -0.1,
    fontWeight: FontWeight.w400,
  );

  static const small = TextStyle(
    fontSize: 12.5,
    height: 1.45,
    letterSpacing: -0.05,
    fontWeight: FontWeight.w400,
  );
}

abstract final class GolemTheme {
  static ThemeData light() => _build(Brightness.light, GolemPalette.light);

  static ThemeData dark() => _build(Brightness.dark, GolemPalette.dark);

  static ThemeData _build(Brightness brightness, GolemPalette p) {
    final isDark = brightness == Brightness.dark;
    final scheme = ColorScheme(
      brightness: brightness,
      primary: p.fg,
      onPrimary: p.bg,
      secondary: p.fg,
      onSecondary: p.bg,
      error: isDark ? const Color(0xFFFF7A7A) : const Color(0xFFB3261E),
      onError: isDark ? const Color(0xFF2A0000) : const Color(0xFFFFFFFF),
      surface: p.bg,
      onSurface: p.fg,
      surfaceContainerHighest: p.fill,
      onSurfaceVariant: p.muted,
      outline: p.line,
      outlineVariant: p.line,
      shadow: const Color(0x00000000),
      scrim: const Color(0x99000000),
      inverseSurface: p.fg,
      onInverseSurface: p.bg,
      inversePrimary: p.bg,
    );

    final baseText = const TextTheme(
      displayLarge: GolemType.display,
      displayMedium: TextStyle(
        fontFamily: GolemType.serif,
        fontSize: 38,
        height: 1.03,
        letterSpacing: -0.6,
      ),
      headlineMedium: GolemType.headline,
      titleLarge: TextStyle(
        fontSize: 20,
        height: 1.25,
        letterSpacing: -0.25,
        fontWeight: FontWeight.w600,
      ),
      titleMedium: TextStyle(
        fontSize: 16,
        height: 1.3,
        letterSpacing: -0.15,
        fontWeight: FontWeight.w600,
      ),
      bodyLarge: GolemType.body,
      bodyMedium: GolemType.small,
      labelLarge: TextStyle(
        fontSize: 14,
        height: 1.2,
        letterSpacing: -0.1,
        fontWeight: FontWeight.w600,
      ),
      labelSmall: GolemType.label,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: p.bg,
      canvasColor: p.bg,
      fontFamily: GolemType.sans,
      textTheme: baseText.apply(bodyColor: p.fg, displayColor: p.fg),
      dividerColor: p.line,
      splashFactory: InkSparkle.splashFactory,
      highlightColor: p.fg.withValues(alpha: 0.04),
      splashColor: p.fg.withValues(alpha: 0.05),
      hoverColor: p.fg.withValues(alpha: 0.03),
      extensions: <ThemeExtension<dynamic>>[p],
      appBarTheme: AppBarTheme(
        backgroundColor: p.bg,
        foregroundColor: p.fg,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        systemOverlayStyle: isDark
            ? SystemUiOverlayStyle.light.copyWith(
                statusBarColor: Colors.transparent,
                systemNavigationBarColor: p.bg,
              )
            : SystemUiOverlayStyle.dark.copyWith(
                statusBarColor: Colors.transparent,
                systemNavigationBarColor: p.bg,
              ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: false,
        isDense: true,
        border: InputBorder.none,
        hintStyle: TextStyle(color: p.faint, fontSize: 16, height: 1.5),
        contentPadding: EdgeInsets.zero,
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: p.fg,
        selectionColor: p.fg.withValues(alpha: 0.14),
        selectionHandleColor: p.fg,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: p.bg,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: p.line),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: p.fg,
        contentTextStyle: TextStyle(color: p.bg, fontSize: 13.5, height: 1.4),
        behavior: SnackBarBehavior.floating,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: p.accent,
        linearTrackColor: p.line,
        circularTrackColor: p.line,
        linearMinHeight: 2,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: p.bg,
        surfaceTintColor: Colors.transparent,
        modalBackgroundColor: p.bg,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
        ),
      ),
      drawerTheme: DrawerThemeData(
        backgroundColor: p.bg,
        surfaceTintColor: Colors.transparent,
        scrimColor: isDark ? const Color(0x99000000) : const Color(0x33000000),
        shape: const RoundedRectangleBorder(),
      ),
      pageTransitionsTheme: PageTransitionsTheme(
        builders: <TargetPlatform, PageTransitionsBuilder>{
          TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        },
      ),
    );
  }
}
