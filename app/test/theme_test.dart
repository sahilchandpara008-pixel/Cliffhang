import 'package:cliffhang/core/theme.dart';
import 'package:cliffhang/widgets/common.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {

  for (final t in [('light', lightTheme), ('dark', darkTheme)]) {
    testWidgets('empty state and panel render in ${t.$1} theme', (tester) async {
      await tester.pumpWidget(MaterialApp(
        theme: t.$2,
        home: const Scaffold(
          body: Column(children: [
            Panel(child: Text('Panel')),
            Expanded(child: EmptyState(icon: Icons.bookmarks_rounded, title: 'Nothing saved yet', message: 'Tap Save.')),
          ]),
        ),
      ));
      expect(find.text('Nothing saved yet'), findsOneWidget);
      expect(find.text('Panel'), findsOneWidget);
    });
  }

  test('palettes keep text readable', () {
    double lum(Color c) => c.computeLuminance();
    double contrast(Color a, Color b) {
      final x = lum(a), y = lum(b);
      return (x > y ? x + 0.05 : y + 0.05) / (x > y ? y + 0.05 : x + 0.05);
    }

    for (final p in [Palette.dark, Palette.light]) {
      expect(contrast(p.text, p.bg), greaterThan(7), reason: 'body text');
      expect(contrast(p.muted, p.bg), greaterThan(4.5), reason: 'muted text');
      expect(contrast(p.onPrimary, p.primary), greaterThan(4.5), reason: 'button text');
    }
  });
}
