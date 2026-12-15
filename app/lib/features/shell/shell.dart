import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme.dart';

/// Bottom navigation: For You · Discover · Rewards · My List · Profile.
/// On the For You tab the bar is always dark, so it sits cleanly under the video.
class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.shell});
  final StatefulNavigationShell shell;

  static const _items = [
    (Icons.home_outlined, Icons.home_rounded, 'For You'),
    (Icons.search_rounded, Icons.search_rounded, 'Discover'),
    (Icons.redeem_outlined, Icons.redeem_rounded, 'Rewards'),
    (Icons.bookmark_outline_rounded, Icons.bookmark_rounded, 'My List'),
    (Icons.person_outline_rounded, Icons.person_rounded, 'Profile'),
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
                          color: Colors.transparent,
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: Icon(
                          i == shell.currentIndex ? _items[i].$2 : _items[i].$1,
                          color: i == shell.currentIndex ? p.text : p.faint,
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
