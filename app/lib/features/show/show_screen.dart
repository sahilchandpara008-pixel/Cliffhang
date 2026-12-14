import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme.dart';
import '../../data/models.dart';
import '../../data/state.dart';
import '../../widgets/common.dart';
import '../player/episodes_sheet.dart';

/// Show page: banner, facts, synopsis, warnings, Play/Resume, My List, episode grid.
class ShowScreen extends ConsumerStatefulWidget {
  const ShowScreen({super.key, required this.showId});
  final String showId;
  @override
  ConsumerState<ShowScreen> createState() => _ShowScreenState();
}

class _ShowScreenState extends ConsumerState<ShowScreen> {
  bool _more = false;

  @override
  void initState() {
    super.initState();
    ref.read(apiProvider).log('show_open', showId: widget.showId).ignore();
  }

  Future<void> _toggleSave(Show s) async {
    setState(() => s.bookmarked = !s.bookmarked);
    final on = await ref.read(apiProvider).toggleBookmark(s.id);
    if (!mounted) return;
    setState(() => s.bookmarked = on);
    ref.invalidate(myListProvider);
    toast(context, on ? 'Saved to My List' : 'Removed from My List');
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final async = ref.watch(showProvider(widget.showId));
    return Scaffold(
      body: async.when(
        loading: () => const Loading(),
        error: (_, _) => ErrorView(onRetry: () => ref.invalidate(showProvider(widget.showId))),
        data: (s) {
          if (s == null) {
            return EmptyState(
              icon: Icons.movie_filter_rounded,
              title: 'Not available',
              message: "This series isn't available right now.",
              action: 'Go back',
              onAction: () => context.pop(),
            );
          }
          final resume = s.resumeEpisodeId == null ? null : s.episodes.where((e) => e.id == s.resumeEpisodeId).firstOrNull;
          final startNumber = resume == null ? 1 : (s.progressCompleted ? resume.number + 1 : resume.number).clamp(1, s.episodes.length);
          final freeCount = s.episodes.where((e) => !e.isLocked).length;
          return CustomScrollView(slivers: [
            SliverAppBar(
              pinned: true,
              stretch: true,
              expandedHeight: 360,
              backgroundColor: p.bg,
              leading: Padding(
                padding: const EdgeInsets.all(8),
                child: CircleAvatar(
                  backgroundColor: Colors.black38,
                  child: IconButton(icon: const Icon(Icons.arrow_back_rounded, color: Colors.white, size: 20), onPressed: () => context.pop()),
                ),
              ),
              flexibleSpace: FlexibleSpaceBar(
                stretchModes: const [StretchMode.zoomBackground],
                background: Stack(fit: StackFit.expand, children: [
                  NetImage(s.bannerUrl ?? s.posterUrl, title: s.title),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Colors.black26, Colors.transparent, p.bg],
                        stops: const [0, 0.45, 1],
                      ),
                    ),
                  ),
                ]),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
              sliver: SliverList.list(children: [
                Text(s.title, style: heading(28, color: p.text, height: 1.15)),
                const SizedBox(height: 12),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  Pill(text: s.ageRating, color: p.accent.withValues(alpha: 0.16), textColor: p.accent),
                  for (final g in s.genres.take(3)) Pill(text: g),
                  Pill(text: '${s.episodes.length} episodes'),
                ]),
                const SizedBox(height: 16),
                GestureDetector(
                  onTap: () => setState(() => _more = !_more),
                  child: Text(s.synopsis,
                      maxLines: _more ? 20 : 3, overflow: TextOverflow.ellipsis, style: body(14, color: p.muted, height: 1.55)),
                ),
                if (s.contentWarnings.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Icon(Icons.info_outline_rounded, size: 16, color: p.faint),
                    const SizedBox(width: 6),
                    Expanded(child: Text('Content warning: ${s.contentWarnings.join(', ')}', style: body(12, color: p.faint))),
                  ]),
                ],
                const SizedBox(height: 20),
                Row(children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: s.episodes.isEmpty ? null : () => context.push('/play/${s.id}?ep=$startNumber'),
                      icon: const Icon(Icons.play_arrow_rounded),
                      label: Text(resume == null ? 'Play Episode 1' : 'Resume Episode $startNumber'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  SizedBox(
                    width: 52,
                    height: 52,
                    child: OutlinedButton(
                      onPressed: () => _toggleSave(s),
                      style: OutlinedButton.styleFrom(padding: EdgeInsets.zero, minimumSize: const Size(52, 52)),
                      child: Icon(s.bookmarked ? Icons.bookmark_rounded : Icons.bookmark_add_outlined,
                          color: s.bookmarked ? p.accent : p.text),
                    ),
                  ),
                ]),
                const SizedBox(height: 28),
                Text('Episodes', style: heading(18, color: p.text)),
                const SizedBox(height: 4),
                if (s.episodes.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 24),
                    child: Text('Episodes are coming soon.', style: body(14, color: p.muted)),
                  )
                else
                  EpisodeGrid(
                    show: s,
                    embedded: true,
                    current: resume?.number,
                    onPick: (n) => context.push('/play/${s.id}?ep=$n'),
                  ),
                if (freeCount > 0) ...[
                  const SizedBox(height: 14),
                  Text('Episodes 1–$freeCount are free. Unlock the rest with coins you earn, or with a pass.',
                      style: body(12, color: p.faint, height: 1.45)),
                ],
                const SizedBox(height: 40),
              ]),
            ),
          ]);
        },
      ),
    );
  }
}
