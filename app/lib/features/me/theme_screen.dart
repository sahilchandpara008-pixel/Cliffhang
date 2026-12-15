import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme.dart';
import '../../data/settings.dart';
import '../../widgets/common.dart';

/// Appearance: Device default, Light or Dark. Videos always play on a dark screen.
class ThemeScreen extends ConsumerWidget {
  const ThemeScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.pal;
    final mode = ref.watch(themeModeProvider);
    final options = [
      (ThemeMode.system, 'Device default', 'Follows your phone setting', Icons.brightness_auto_rounded),
      (ThemeMode.light, 'Light', 'Bright and easy to read in daylight', Icons.light_mode_rounded),
      (ThemeMode.dark, 'Dark', 'Easy on the eyes at night', Icons.dark_mode_rounded),
    ];
    return Scaffold(
      appBar: AppBar(title: const Text('Appearance')),
      body: ListView(padding: const EdgeInsets.all(20), children: [
        Row(children: [
          Expanded(child: _Preview(palette: Palette.light, selected: mode == ThemeMode.light)),
          const SizedBox(width: 12),
          Expanded(child: _Preview(palette: Palette.dark, selected: mode == ThemeMode.dark)),
        ]),
        const SizedBox(height: 20),
        Panel(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: RadioGroup<ThemeMode>(
            groupValue: mode,
            onChanged: (m) => ref.read(themeModeProvider.notifier).set(m ?? ThemeMode.system),
            child: Column(children: [
              for (final o in options)
                RadioListTile<ThemeMode>(
                  value: o.$1,
                  secondary: Icon(o.$4, color: p.muted),
                  title: Text(o.$2, style: body(14, weight: FontWeight.w600, color: p.text)),
                  subtitle: Text(o.$3, style: body(12, color: p.faint)),
                ),
            ]),
          ),
        ),
        const SizedBox(height: 14),
        Text('Episodes always play on a dark screen.', style: body(12, color: p.faint)),
      ]),
    );
  }
}

class _Preview extends StatelessWidget {
  const _Preview({required this.palette, required this.selected});
  final Palette palette;
  final bool selected;
  @override
  Widget build(BuildContext context) {
    final p = palette;
    return AspectRatio(
      aspectRatio: 0.75,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: p.bg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: selected ? context.pal.primary : context.pal.line, width: selected ? 2.5 : 1),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(height: 10, width: 60, decoration: BoxDecoration(color: p.text, borderRadius: BorderRadius.circular(5))),
          const SizedBox(height: 10),
          Expanded(child: Container(decoration: BoxDecoration(gradient: p.heroGradient, borderRadius: BorderRadius.circular(12)))),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(child: Container(height: 26, decoration: BoxDecoration(color: p.primary, borderRadius: BorderRadius.circular(13)))),
            const SizedBox(width: 6),
            Container(width: 26, height: 26, decoration: BoxDecoration(color: p.accent, shape: BoxShape.circle)),
          ]),
        ]),
      ),
    );
  }
}
