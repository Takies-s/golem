import 'package:flutter/material.dart';

@immutable
class LabPalette extends ThemeExtension<LabPalette> {
  const LabPalette({
    required this.bg,
    required this.fg,
    required this.muted,
    required this.faint,
    required this.line,
    required this.fill,
    required this.accent,
    required this.blob,
  });

  final Color bg;
  final Color fg;
  final Color muted;
  final Color faint;
  final Color line;
  final Color fill;
  final Color accent;
  final Color blob;

  static const light = LabPalette(
    bg: Color(0xFFEAF6FF),
    fg: Color(0xFF10141E),
    muted: Color(0xFF5B6473),
    faint: Color(0xFF9099A8),
    line: Color(0xFFD5E3F0),
    fill: Color(0xFFFFFFFF),
    accent: Color(0xFF5B7CFA),
    blob: Color(0xFF6D5EF8),
  );

  static const dark = LabPalette(
    bg: Color(0xFF0B0E16),
    fg: Color(0xFFF4F6FB),
    muted: Color(0xFFA2A9B8),
    faint: Color(0xFF6C7485),
    line: Color(0xFF202634),
    fill: Color(0xFF151A26),
    accent: Color(0xFFA99BFF),
    blob: Color(0xFF8B7CFF),
  );

  static LabPalette of(BuildContext context) =>
      Theme.of(context).extension<LabPalette>() ?? light;

  @override
  LabPalette copyWith({
    Color? bg,
    Color? fg,
    Color? muted,
    Color? faint,
    Color? line,
    Color? fill,
    Color? accent,
    Color? blob,
  }) {
    return LabPalette(
      bg: bg ?? this.bg,
      fg: fg ?? this.fg,
      muted: muted ?? this.muted,
      faint: faint ?? this.faint,
      line: line ?? this.line,
      fill: fill ?? this.fill,
      accent: accent ?? this.accent,
      blob: blob ?? this.blob,
    );
  }

  @override
  LabPalette lerp(LabPalette? other, double t) {
    if (other == null) return this;
    return LabPalette(
      bg: Color.lerp(bg, other.bg, t)!,
      fg: Color.lerp(fg, other.fg, t)!,
      muted: Color.lerp(muted, other.muted, t)!,
      faint: Color.lerp(faint, other.faint, t)!,
      line: Color.lerp(line, other.line, t)!,
      fill: Color.lerp(fill, other.fill, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      blob: Color.lerp(blob, other.blob, t)!,
    );
  }
}

abstract final class LabType {
  static const display = TextStyle(
    fontFamily: 'InstrumentSerif',
    fontSize: 40,
    height: 1.05,
    letterSpacing: -0.6,
  );
  static const wordmark = TextStyle(
    fontFamily: 'InstrumentSerif',
    fontSize: 24,
    height: 1,
  );
  static const body = TextStyle(
    fontFamily: 'InstrumentSans',
    fontSize: 16,
    height: 1.5,
  );
  static const small = TextStyle(
    fontFamily: 'InstrumentSans',
    fontSize: 12.5,
    height: 1.4,
  );
}

abstract final class LabTheme {
  static ThemeData light() => _build(Brightness.light, LabPalette.light);
  static ThemeData dark() => _build(Brightness.dark, LabPalette.dark);

  static ThemeData _build(Brightness brightness, LabPalette p) {
    final isDark = brightness == Brightness.dark;
    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: ColorScheme(
        brightness: brightness,
        primary: p.accent,
        onPrimary: p.fill,
        secondary: p.accent,
        onSecondary: p.fill,
        error: isDark ? const Color(0xFFFF8A8A) : const Color(0xFFC43D3D),
        onError: p.fill,
        surface: p.bg,
        onSurface: p.fg,
        surfaceContainerHighest: p.fill,
        onSurfaceVariant: p.muted,
        outline: p.line,
        outlineVariant: p.line,
        shadow: Colors.transparent,
        scrim: const Color(0x99000000),
        inverseSurface: p.fg,
        onInverseSurface: p.bg,
        inversePrimary: p.accent,
      ),
      scaffoldBackgroundColor: p.bg,
      canvasColor: p.bg,
      fontFamily: 'InstrumentSans',
      textTheme: TextTheme(
        displayLarge: LabType.display,
        bodyLarge: LabType.body,
        bodyMedium: LabType.small,
      ).apply(bodyColor: p.fg, displayColor: p.fg),
      extensions: <ThemeExtension<dynamic>>[p],
      progressIndicatorTheme: ProgressIndicatorThemeData(color: p.accent),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: p.accent,
          foregroundColor: p.fill,
        ),
      ),
    );
  }
}
