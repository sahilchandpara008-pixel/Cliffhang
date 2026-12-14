import 'package:material_ui/material_ui.dart';

/// Cliffhang "Midnight Violet" design system (approved option B), in dark and light.
/// Violet is the action colour, mint is the highlight (active tab, progress, coins).
/// Video screens always use the dark palette. See docs/02-DESIGN.md.
@immutable
class Palette extends ThemeExtension<Palette> {
  const Palette({
    required this.bg,
    required this.surface1,
    required this.surface2,
    required this.line,
    required this.text,
    required this.muted,
    required this.faint,
    required this.primary,
    required this.primaryHi,
    required this.onPrimary,
    required this.accent,
    required this.onAccent,
    required this.success,
    required this.danger,
    required this.isDark,
  });

  final Color bg, surface1, surface2, line, text, muted, faint;
  final Color primary, primaryHi, onPrimary, accent, onAccent, success, danger;
  final bool isDark;

  static const dark = Palette(
    bg: Color(0xFF0E0B1A),
    surface1: Color(0xFF1B1630),
    surface2: Color(0xFF251E42),
    line: Color(0xFF332A5C),
    text: Color(0xFFF4F1FF),
    muted: Color(0xFFB9B2D6),
    faint: Color(0xFF8F88B3),
    primary: Color(0xFF6D4AFF),
    primaryHi: Color(0xFF8B6CFF),
    onPrimary: Color(0xFFFFFFFF),
    accent: Color(0xFF5EEAD4),
    onAccent: Color(0xFF0B1F1C),
    success: Color(0xFF8FE3A8),
    danger: Color(0xFFFF9AA8),
    isDark: true,
  );

  static const light = Palette(
    bg: Color(0xFFF7F5FF),
    surface1: Color(0xFFFFFFFF),
    surface2: Color(0xFFEFEBFF),
    line: Color(0xFFE0D9FA),
    text: Color(0xFF16112B),
    muted: Color(0xFF5E5780),
    faint: Color(0xFF8F88B3),
    primary: Color(0xFF5B3BF0),
    primaryHi: Color(0xFF6D4AFF),
    onPrimary: Color(0xFFFFFFFF),
    accent: Color(0xFF0E9F8A),
    onAccent: Color(0xFFFFFFFF),
    success: Color(0xFF1F9D55),
    danger: Color(0xFFD6334A),
    isDark: false,
  );

  LinearGradient get primaryGradient =>
      LinearGradient(colors: [primaryHi, primary], begin: Alignment.topLeft, end: Alignment.bottomRight);

  LinearGradient get heroGradient => LinearGradient(
        colors: isDark ? const [Color(0xFF2A1A80), Color(0xFF140F26)] : const [Color(0xFF6D4AFF), Color(0xFF3B2A8C)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      );

  @override
  Palette copyWith() => this;

  @override
  Palette lerp(ThemeExtension<Palette>? other, double t) => t < 0.5 ? this : (other as Palette? ?? this);
}

extension PaletteX on BuildContext {
  Palette get pal => Theme.of(this).extension<Palette>() ?? Palette.dark;
}

class Gap {
  static const xs = 4.0, s = 8.0, m = 12.0, l = 16.0, xl = 24.0, xxl = 32.0;
}

/// Sora everywhere (approved with option B). Headings 600/700, body 400/500.
TextStyle heading(double size, {FontWeight weight = FontWeight.w700, Color? color, double? height}) =>
    TextStyle(fontFamily: 'Sora', fontSize: size, fontWeight: weight, color: color, height: height, letterSpacing: -0.3);

TextStyle body(double size, {FontWeight weight = FontWeight.w400, Color? color, double? height}) =>
    TextStyle(fontFamily: 'Sora', fontSize: size, fontWeight: weight, color: color, height: height, letterSpacing: -0.1);

ThemeData buildTheme(Palette p) {
  final base = ThemeData(brightness: p.isDark ? Brightness.dark : Brightness.light, useMaterial3: true, fontFamily: 'Sora');
  final scheme = ColorScheme(
    brightness: p.isDark ? Brightness.dark : Brightness.light,
    primary: p.primary,
    onPrimary: p.onPrimary,
    secondary: p.accent,
    onSecondary: p.onAccent,
    surface: p.surface1,
    onSurface: p.text,
    error: p.danger,
    onError: Colors.white,
  );
  const pill = StadiumBorder();
  return base.copyWith(
    extensions: [p],
    colorScheme: scheme,
    scaffoldBackgroundColor: p.bg,
    canvasColor: p.bg,
    dividerColor: p.line,
    dividerTheme: DividerThemeData(color: p.line, thickness: 1, space: 1),
    textTheme: base.textTheme.apply(fontFamily: 'Sora', bodyColor: p.text, displayColor: p.text),
    iconTheme: IconThemeData(color: p.text),
    appBarTheme: AppBarTheme(
      backgroundColor: p.bg,
      foregroundColor: p.text,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: heading(20, color: p.text),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: p.surface1,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      dragHandleColor: p.line,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: p.surface1,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      titleTextStyle: heading(18, color: p.text),
      contentTextStyle: body(14, color: p.muted, height: 1.45),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: p.primary,
        foregroundColor: p.onPrimary,
        disabledBackgroundColor: p.surface2,
        disabledForegroundColor: p.faint,
        minimumSize: const Size.fromHeight(52),
        shape: pill,
        textStyle: heading(15, weight: FontWeight.w600),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: p.text,
        side: BorderSide(color: p.line, width: 1.5),
        minimumSize: const Size.fromHeight(52),
        shape: pill,
        textStyle: heading(15, weight: FontWeight.w600),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: p.isDark ? p.accent : p.primary, textStyle: body(14, weight: FontWeight.w600)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: p.surface2,
      hintStyle: body(14, color: p.faint),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: p.primary, width: 1.5)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: p.isDark ? p.surface2 : p.text,
      contentTextStyle: body(14, color: p.isDark ? p.text : p.bg),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? Colors.white : p.faint),
      trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? p.primary : p.surface2),
      trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
    ),
    tabBarTheme: TabBarThemeData(
      labelColor: p.text,
      unselectedLabelColor: p.faint,
      indicatorColor: p.primary,
      indicatorSize: TabBarIndicatorSize.label,
      dividerColor: Colors.transparent,
      labelStyle: heading(15, weight: FontWeight.w600),
      unselectedLabelStyle: heading(15, weight: FontWeight.w500),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(color: p.primary, linearTrackColor: p.surface2),
    listTileTheme: ListTileThemeData(iconColor: p.muted, textColor: p.text),
  );
}

final darkTheme = buildTheme(Palette.dark);
final lightTheme = buildTheme(Palette.light);
