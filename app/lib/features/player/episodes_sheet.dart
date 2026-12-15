import 'package:material_ui/material_ui.dart';

import '../../core/theme.dart';
import '../../data/models.dart';

/// Episode grid in ranges of 30, with free / unlocked / locked marks.
/// Returns the chosen episode number.
Future<int?> showEpisodesSheet(BuildContext context, Show show, {int? current, bool dark = true}) {
  return showModalBottomSheet<int>(
    context: context,
    isScrollControlled: true,
    useRootNavigator: true,
    backgroundColor: dark ? Palette.dark.surface1 : null,
    builder: (ctx) => Theme(
      data: dark ? darkTheme : Theme.of(context),
      child: DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.66,
        maxChildSize: 0.92,
        builder: (_, scroll) => EpisodeGrid(show: show, current: current, scroll: scroll, onPick: (n) => Navigator.pop(ctx, n)),
      ),
    ),
  );
}

class EpisodeGrid extends StatefulWidget {
  const EpisodeGrid({super.key, required this.show, this.current, this.scroll, required this.onPick, this.embedded = false});
  final Show show;
  final int? current;
  final ScrollController? scroll;
  final ValueChanged<int> onPick;
  final bool embedded;
  @override
  State<EpisodeGrid> createState() => _EpisodeGridState();
}

class _EpisodeGridState extends State<EpisodeGrid> {
  static const _per = 30;
  late int _range = ((widget.current ?? 1) - 1) ~/ _per;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final eps = widget.show.episodes;
    final ranges = (eps.length / _per).ceil().clamp(1, 999);
    final visible = eps.skip(_range * _per).take(_per).toList();
    final freeCount = eps.where((e) => !e.isLocked).length;

    final header = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      if (!widget.embedded) ...[
        Text(widget.show.title, style: heading(18, color: p.text)),
        const SizedBox(height: 4),
      ],
      Text('${eps.length} episodes · first $freeCount free', style: body(13, color: p.muted)),
      if (ranges > 1) ...[
        const SizedBox(height: 12),
        SizedBox(
          height: 34,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: ranges,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (_, i) {
              final from = i * _per + 1;
              final to = ((i + 1) * _per).clamp(1, eps.length);
              final sel = i == _range;
              return ChoiceChip(
                label: Text('$from–$to'),
                selected: sel,
                showCheckmark: false,
                onSelected: (_) => setState(() => _range = i),
                labelStyle: body(12, weight: FontWeight.w600, color: sel ? p.onPrimary : p.text),
                selectedColor: p.primary,
                backgroundColor: p.surface2,
                side: BorderSide.none,
                shape: const StadiumBorder(),
              );
            },
          ),
        ),
      ],
      const SizedBox(height: 14),
    ]);

    final grid = GridView.builder(
      controller: widget.scroll,
      shrinkWrap: widget.embedded,
      physics: widget.embedded ? const NeverScrollableScrollPhysics() : null,
      padding: EdgeInsets.zero,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 6, mainAxisSpacing: 8, crossAxisSpacing: 8),
      itemCount: visible.length,
      itemBuilder: (_, i) => _Tile(ep: visible[i], current: visible[i].number == widget.current, onTap: () => widget.onPick(visible[i].number)),
    );

    if (widget.embedded) return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [header, grid]);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [header, Expanded(child: grid)]),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({required this.ep, required this.current, required this.onTap});
  final Episode ep;
  final bool current;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final locked = ep.access == Access.locked;
    final unlocked = ep.access == Access.unlocked;
    return Semantics(
      button: true,
      label: 'Episode ${ep.number}${locked ? ', locked' : ''}',
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          decoration: BoxDecoration(
            color: current ? p.primary : p.surface2,
            borderRadius: BorderRadius.circular(10),
            border: current ? null : Border.all(color: p.line.withValues(alpha: 0.6)),
          ),
          child: Stack(children: [
            Center(
              child: Text('${ep.number}',
                  style: heading(15, weight: FontWeight.w600, color: current ? p.onPrimary : (locked ? p.faint : p.text))),
            ),
            if (locked || unlocked)
              Positioned(
                right: 4,
                top: 4,
                child: Icon(locked ? Icons.lock_rounded : Icons.check_circle_rounded,
                    size: 11, color: current ? p.onPrimary : (locked ? p.faint : p.accent)),
              ),
          ]),
        ),
      ),
    );
  }
}
