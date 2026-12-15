import 'package:material_ui/material_ui.dart';

/// Cliffhang "cinematic black" design system, in dark and light.
/// Red is the action colour, gold is for coins and rewards, artwork carries the rest.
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
    bg: Color(0xFF0B0B0D),
    surface1: Color(0xFF16161A),
    surface2: Color(0xFF202026),
    line: Color(0xFF2A2A31),
    text: Color(0xFFFFFFFF),
    muted: Color(0xFFA6A6B0),
    faint: Color(0xFF8B8B96),
    primary: Color(0xFFE3243B),
    primaryHi: Color(0xFFFF6B72),
    onPrimary: Color(0xFFFFFFFF),
    accent: Color(0xFFF5C14B),
    onAccent: Color(0xFF231700),
    success: Color(0xFF39D98A),
    danger: Color(0xFFFF7A80),
    isDark: true,
  );

  static const light = Palette(
    bg: Color(0xFFF7F7F8),
    surface1: Color(0xFFFFFFFF),
    surface2: Color(0xFFEEEEF1),
    line: Color(0xFFE1E1E6),
    text: Color(0xFF0B0B0D),
    muted: Color(0xFF55555F),
    faint: Color(0xFF6B6B76),
    primary: Color(0xFFD81B36),
    primaryHi: Color(0xFFE3243B),
    onPrimary: Color(0xFFFFFFFF),
    accent: Color(0xFF8A5A00),
    onAccent: Color(0xFFFFFFFF),
    success: Color(0xFF12804A),
    danger: Color(0xFFC81D33),
    isDark: false,
  );

  LinearGradient get primaryGradient =>
      const LinearGradient(colors: [Color(0xFFE3243B), Color(0xFFC81D33)], begin: Alignment.topLeft, end: Alignment.bottomRight);

  /// Dark, warm panel used behind white text (coin balance, profile header, poster placeholders).
  LinearGradient get heroGradient => const LinearGradient(
        colors: [Color(0xFF2A2110), Color(0xFF16161A)],
        stops: [0, 0.62],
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

/// Inter for everything you read and tap; Anton (see [display]) for show titles only.
TextStyle heading(double size, {FontWeight weight = FontWeight.w700, Color? color, double? height}) =>
    TextStyle(fontFamily: 'Inter', fontSize: size, fontWeight: weight, color: color, height: height, letterSpacing: -0.3);

/// Tall poster lettering for show titles. Pass the title in upper case.
TextStyle display(double size, {Color? color, double height = 1.02}) =>
    TextStyle(fontFamily: 'Anton', fontSize: size, fontWeight: FontWeight.w400, color: color, height: height, letterSpacing: size * 0.012);

TextStyle body(double size, {FontWeight weight = FontWeight.w400, Color? color, double? height}) =>
    TextStyle(fontFamily: 'Inter', fontSize: size, fontWeight: weight, color: color, height: height, letterSpacing: -0.1);

ThemeData buildTheme(Palette p) {
  final base = ThemeData(brightness: p.isDark ? Brightness.dark : Brightness.light, useMaterial3: true, fontFamily: 'Inter');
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
  final pill = RoundedRectangleBorder(borderRadius: BorderRadius.circular(12));
  return base.copyWith(
    extensions: [p],
    colorScheme: scheme,
    scaffoldBackgroundColor: p.bg,
    canvasColor: p.bg,
    dividerColor: p.line,
    dividerTheme: DividerThemeData(color: p.line, thickness: 1, space: 1),
    textTheme: base.textTheme.apply(fontFamily: 'Inter', bodyColor: p.text, displayColor: p.text),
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
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: p.surface1,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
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
        textStyle: heading(16, weight: FontWeight.w700),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: p.text,
        side: BorderSide(color: p.line, width: 1.5),
        minimumSize: const Size.fromHeight(52),
        shape: pill,
        textStyle: heading(16, weight: FontWeight.w700),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: p.isDark ? p.text : p.primary, textStyle: body(14, weight: FontWeight.w600)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: p.surface2,
      hintStyle: body(14, color: p.faint),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: p.primary, width: 1.5)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: p.isDark ? p.surface2 : p.text,
      contentTextStyle: body(14, color: p.isDark ? p.text : p.bg),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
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
