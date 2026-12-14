import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../services/prefs.dart';

/// Theme choice: Device default (follows the phone), Light or Dark.
class ThemeModeNotifier extends Notifier<ThemeMode> {
  @override
  ThemeMode build() => switch (Prefs.I.themeMode) { 1 => ThemeMode.light, 2 => ThemeMode.dark, _ => ThemeMode.system };

  void set(ThemeMode m) {
    Prefs.I.themeMode = switch (m) { ThemeMode.light => 1, ThemeMode.dark => 2, _ => 0 };
    state = m;
  }
}

final themeModeProvider = NotifierProvider<ThemeModeNotifier, ThemeMode>(ThemeModeNotifier.new);
