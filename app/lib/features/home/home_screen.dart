import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme.dart';
import '../../data/models.dart';
import '../../data/state.dart';
import '../../widgets/common.dart';

/// Discover: hero carousel, continue watching, trending ranks, new, genre rows.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.pal;
    final async = ref.watch(homeProvider);
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: () => ref.refresh(homeProvider.future),
          child: CustomScrollView(slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 16, 4),
                child: Row(children: [
                  Text('Discover', style: heading(26, color: p.text)),
                  const Spacer(),
                  const CoinPill(),
                ]),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                child: GestureDetector(
                  onTap: () => context.push('/search'),
                  child: Container(
                    height: 50,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    decoration: BoxDecoration(color: p.surface2, borderRadius: BorderRadius.circular(25)),
                    child: Row(children: [
                      Icon(Icons.search_rounded, color: p.faint),
                      const SizedBox(width: 10),
                      Text('Search shows and genres', style: body(14, color: p.faint)),
                    ]),
                  ),
                ),
              ),
            ),
            ...async.when(
              loading: () => [const SliverToBoxAdapter(child: _HomeSkeleton())],
              error: (_, _) => [SliverFillRemaining(child: ErrorView(onRetry: () => ref.invalidate(homeProvider)))],
              data: (rows) {
                if (rows.isEmpty) {
                  return [
                    const SliverFillRemaining(
                      hasScrollBody: false,
                      child: EmptyState(
                        icon: Icons.explore_rounded,
                        title: 'Nothing here yet',
                        message: 'New Cliffhang originals will show up here soon.',
                      ),
                    ),
                  ];
                }
                final featured = rows.where((r) => r.kind == 'featured').expand((r) => r.items).toList();
                final genres = {for (final r in rows) for (final s in r.items) ...s.genres}.take(10).toList();
                return [
                  if (featured.isNotEmpty) SliverToBoxAdapter(child: _Hero(shows: featured.take(6).toList())),
                  if (genres.isNotEmpty)
                    SliverToBoxAdapter(
                      child: SizedBox(
                        height: 56,
                        child: ListView.separated(
                          padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
                          scrollDirection: Axis.horizontal,
                          itemCount: genres.length,
                          separatorBuilder: (_, _) => const SizedBox(width: 8),
                          itemBuilder: (_, i) => GenreChip(genres[i], onTap: () => context.push('/search?q=${Uri.encodeComponent(genres[i])}')),
                        ),
                      ),
                    ),
                  for (final r in rows.where((r) => r.kind != 'featured')) SliverToBoxAdapter(child: _Row(row: r)),
                  const SliverToBoxAdapter(child: SizedBox(height: 32)),
                ];
              },
            ),
          ]),
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.row});
  final HomeRow row;
  @override
  Widget build(BuildContext context) {
    final trending = row.kind == 'trending';
    final cont = row.kind == 'continue';
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SectionHeader(row.title),
      SizedBox(
        height: trending ? 238 : 232,
        child: ListView.separated(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          scrollDirection: Axis.horizontal,
          itemCount: row.items.length,
          separatorBuilder: (_, _) => SizedBox(width: trending ? 10 : 12),
          itemBuilder: (_, i) {
            final s = row.items[i];
            if (cont) {
              return GestureDetector(
                onTap: () => context.push('/play/${s.id}?ep=${s.resumeNumber ?? 1}'),
                child: AbsorbPointer(child: PosterCard(show: s, progress: 0.35)),
              );
            }
            return PosterCard(show: s, rank: trending && i < 10 ? i + 1 : null);
          },
        ),
      ),
    ]);
  }
}

/// Auto-advancing featured banner with dots.
class _Hero extends StatefulWidget {
  const _Hero({required this.shows});
  final List<Show> shows;
  @override
  State<_Hero> createState() => _HeroState();
}

class _HeroState extends State<_Hero> {
  final _c = PageController(viewportFraction: 0.9);
  int _i = 0;
  Timer? _t;

  @override
  void initState() {
    super.initState();
    if (widget.shows.length > 1) {
      _t = Timer.periodic(const Duration(seconds: 5), (_) {
        if (_c.hasClients) _c.animateToPage((_i + 1) % widget.shows.length, duration: const Duration(milliseconds: 500), curve: Curves.easeOutCubic);
      });
    }
  }

  @override
  void dispose() {
    _t?.cancel();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Column(children: [
      const SizedBox(height: 18),
      SizedBox(
        height: 220,
        child: PageView.builder(
          controller: _c,
          itemCount: widget.shows.length,
          onPageChanged: (i) => setState(() => _i = i),
          itemBuilder: (_, i) {
            final s = widget.shows[i];
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: GestureDetector(
                onTap: () => context.push('/show/${s.id}'),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: Stack(fit: StackFit.expand, children: [
                    NetImage(s.bannerUrl ?? s.posterUrl, title: s.title),
                    const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Color(0x00000000), Color(0xE6000000)],
                          stops: [0.35, 1],
                        ),
                      ),
                    ),
                    Positioned(
                      left: 18,
                      right: 18,
                      bottom: 16,
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(s.genres.take(2).join(' · ').toUpperCase(),
                            style: body(11, weight: FontWeight.w700, color: Palette.dark.primaryHi).copyWith(letterSpacing: 0.9)),
                        const SizedBox(height: 4),
                        Row(children: [
                          Expanded(
                            child: Text(s.title.toUpperCase(), maxLines: 1, overflow: TextOverflow.ellipsis, style: display(30, color: Colors.white)),
                          ),
                          Container(
                            width: 44,
                            height: 44,
                            decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                            child: const Icon(Icons.play_arrow_rounded, color: Color(0xFF0B0B0D), size: 28),
                          ),
                        ]),
                      ]),
                    ),
                  ]),
                ),
              ),
            );
          },
        ),
      ),
      if (widget.shows.length > 1) ...[
        const SizedBox(height: 10),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          for (var i = 0; i < widget.shows.length; i++)
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              margin: const EdgeInsets.symmetric(horizontal: 3),
              width: i == _i ? 18 : 6,
              height: 6,
              decoration: BoxDecoration(color: i == _i ? p.text : p.line, borderRadius: BorderRadius.circular(3)),
            ),
        ]),
      ],
    ]);
  }
}

class _HomeSkeleton extends StatelessWidget {
  const _HomeSkeleton();
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 0, 0),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Padding(padding: EdgeInsets.only(right: 20), child: Skeleton(height: 200, radius: 12)),
          const SizedBox(height: 28),
          const Skeleton(width: 140, height: 18, radius: 6),
          const SizedBox(height: 14),
          SizedBox(
            height: 180,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: 4,
              separatorBuilder: (_, _) => const SizedBox(width: 12),
              itemBuilder: (_, _) => const Skeleton(width: 120, height: 180),
            ),
          ),
        ]),
      );
}
