import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme.dart';
import '../../data/models.dart';
import '../../data/state.dart';
import '../../widgets/common.dart';

/// My List: Saved shows and Continue watching.
class MyListScreen extends ConsumerWidget {
  const MyListScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.pal;
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text('My List', style: heading(26, color: p.text)),
          toolbarHeight: 64,
          actions: const [Padding(padding: EdgeInsets.only(right: 16), child: CoinPill())],
          bottom: const TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            padding: EdgeInsets.symmetric(horizontal: 8),
            tabs: [Tab(text: 'Saved'), Tab(text: 'Continue watching')],
          ),
        ),
        body: TabBarView(children: [
          _Grid(provider: myListProvider, emptyTitle: 'Nothing saved yet', emptyMessage: 'Tap Save on any show to keep it here.'),
          _History(),
        ]),
      ),
    );
  }
}

class _Grid extends ConsumerWidget {
  const _Grid({required this.provider, required this.emptyTitle, required this.emptyMessage});
  final FutureProvider<List<Show>> provider;
  final String emptyTitle, emptyMessage;
  @override
  Widget build(BuildContext context, WidgetRef ref) => ref.watch(provider).when(
        loading: () => const Loading(),
        error: (_, _) => ErrorView(onRetry: () => ref.invalidate(provider)),
        data: (shows) => shows.isEmpty
            ? EmptyState(
                icon: Icons.bookmarks_rounded,
                title: emptyTitle,
                message: emptyMessage,
                action: 'Find a show',
                onAction: () => context.go('/discover'),
              )
            : RefreshIndicator(
                onRefresh: () => ref.refresh(provider.future),
                child: GridView.builder(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    childAspectRatio: 0.52,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 16,
                  ),
                  itemCount: shows.length,
                  itemBuilder: (_, i) => LayoutBuilder(builder: (_, c) => PosterCard(show: shows[i], width: c.maxWidth)),
                ),
              ),
      );
}

class _History extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.pal;
    return ref.watch(historyProvider).when(
          loading: () => const Loading(),
          error: (_, _) => ErrorView(onRetry: () => ref.invalidate(historyProvider)),
          data: (shows) => shows.isEmpty
              ? EmptyState(
                  icon: Icons.history_rounded,
                  title: 'Nothing watched yet',
                  message: 'Shows you start will appear here so you can pick up where you left off.',
                  action: 'Start watching',
                  onAction: () => context.go('/feed'),
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
                  itemCount: shows.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (_, i) {
                    final s = shows[i];
                    return Panel(
                      padding: const EdgeInsets.all(10),
                      onTap: () => context.push('/play/${s.id}?ep=${s.resumeNumber ?? 1}'),
                      child: Row(children: [
                        SizedBox(width: 64, height: 90, child: NetImage(s.posterUrl, radius: 12, title: null)),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(s.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: heading(15, color: p.text)),
                            const SizedBox(height: 4),
                            Text('Episode ${s.resumeNumber ?? 1} of ${s.episodeCount}', style: body(12, color: p.muted)),
                            const SizedBox(height: 10),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(3),
                              child: LinearProgressIndicator(
                                value: s.episodeCount == 0 ? 0 : (s.resumeNumber ?? 1) / s.episodeCount,
                                minHeight: 4,
                                color: p.accent,
                              ),
                            ),
                          ]),
                        ),
                        const SizedBox(width: 10),
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(color: p.primary, shape: BoxShape.circle),
                          child: Icon(Icons.play_arrow_rounded, color: p.onPrimary),
                        ),
                      ]),
                    );
                  },
                ),
        );
  }
}
