import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme.dart';

/// Bottom navigation: For You · Discover · Rewards · My List · Profile.
/// On the For You tab the bar is always dark, so it sits cleanly under the video.
class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.shell});
  final StatefulNavigationShell shell;

  static const _items = [
    (Icons.play_circle_outline_rounded, Icons.play_circle_rounded, 'For You'),
    (Icons.explore_outlined, Icons.explore_rounded, 'Discover'),
    (Icons.redeem_outlined, Icons.redeem_rounded, 'Rewards'),
    (Icons.bookmarks_outlined, Icons.bookmarks_rounded, 'My List'),
    (Icons.account_circle_outlined, Icons.account_circle_rounded, 'Profile'),
  ];

  @override
  Widget build(BuildContext context) {
    final onVideo = shell.currentIndex == 0;
    final p = onVideo ? Palette.dark : context.pal;
    final bar = Container(
      decoration: BoxDecoration(color: p.bg, border: Border(top: BorderSide(color: p.line.withValues(alpha: 0.7)))),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 64,
          child: Row(children: [
            for (var i = 0; i < _items.length; i++)
              Expanded(
                child: Semantics(
                  selected: i == shell.currentIndex,
                  button: true,
                  label: _items[i].$3,
                  child: InkResponse(
                    onTap: () => shell.goBranch(i, initialLocation: i == shell.currentIndex),
                    radius: 36,
                    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 3),
                        decoration: BoxDecoration(
                          color: i == shell.currentIndex ? p.accent.withValues(alpha: p.isDark ? 0.14 : 0.16) : Colors.transparent,
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: Icon(
                          i == shell.currentIndex ? _items[i].$2 : _items[i].$1,
                          color: i == shell.currentIndex ? p.accent : p.faint,
                          size: 24,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(_items[i].$3,
                          style: body(11,
                              weight: FontWeight.w600, color: i == shell.currentIndex ? p.text : p.faint)),
                    ]),
                  ),
                ),
              ),
          ]),
        ),
      ),
    );
    return Scaffold(body: shell, bottomNavigationBar: bar);
  }
}
