import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../core/theme.dart';
import '../../data/models.dart';
import '../../data/state.dart';
import '../../services/prefs.dart';
import '../../widgets/common.dart';
import '../player/episode_video.dart';
import '../player/episodes_sheet.dart';
import '../player/overlays.dart';
import '../player/unlock_sheet.dart';

/// For You: one show per vertical swipe, at the episode this viewer should watch next.
class FeedScreen extends ConsumerStatefulWidget {
  const FeedScreen({super.key});
  @override
  ConsumerState<FeedScreen> createState() => _FeedScreenState();
}

class _FeedScreenState extends ConsumerState<FeedScreen> {
  final _pages = PageController();
  final _items = <Show>[];
  int _index = 0;
  bool _loading = true;
  bool _more = true;
  bool _error = false;
  bool _hint = false;

  @override
  void initState() {
    super.initState();
    _load();
    WidgetsBinding.instance.addPostFrameCallback((_) => _askNotificationsOnce());
  }

  /// Android's own "Allow notifications?" box, straight away on first open (Android 13+).
  Future<void> _askNotificationsOnce() async {
    if (Prefs.I.askedNotifications) return;
    Prefs.I.askedNotifications = true;
    await Permission.notification.request();
  }

  Future<void> _load() async {
    try {
      final batch = await ref.read(apiProvider).feed(limit: 8, offset: _items.length);
      if (!mounted) return;
      setState(() {
        _items.addAll(batch);
        _more = batch.length == 8;
        _loading = false;
        _error = false;
        _hint = _items.length > 1 && !Prefs.I.seenSwipeHint;
      });
      if (_items.isNotEmpty) ref.read(apiProvider).log('feed_view').ignore();
    } catch (_) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = true;
        });
      }
    }
  }

  Future<void> _refresh() async {
    setState(() {
      _items.clear();
      _loading = true;
      _index = 0;
    });
    if (_pages.hasClients) _pages.jumpToPage(0);
    await _load();
  }

  void _onPage(int i) {
    setState(() {
      _index = i;
      if (_hint) {
        _hint = false;
        Prefs.I.seenSwipeHint = true;
      }
    });
    if (_more && i >= _items.length - 3) _load();
  }

  Future<void> _unlock(Show s) async {
    final ep = s.episode!;
    final ok = await showUnlockSheet(context, ref, s, ep);
    if (ok && mounted) setState(() {});
  }

  Future<void> _episodes(Show s) async {
    final full = await ref.read(showProvider(s.id).future);
    if (full == null || !mounted) return;
    final n = await showEpisodesSheet(context, full, current: s.episode?.number);
    if (n != null && mounted) context.push('/play/${s.id}?ep=$n');
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: darkTheme,
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Builder(builder: (context) {
          if (_loading && _items.isEmpty) return const Loading();
          if (_error && _items.isEmpty) return ErrorView(onRetry: _refresh);
          if (_items.isEmpty) {
            return EmptyState(
              icon: Icons.movie_creation_outlined,
              title: 'New stories are on the way',
              message: 'The first Cliffhang originals will appear here as soon as they go live.',
              action: 'Refresh',
              onAction: _refresh,
            );
          }
          return Stack(children: [
            RefreshIndicator(
              onRefresh: _refresh,
              color: Palette.dark.primary,
              child: PageView.builder(
                controller: _pages,
                scrollDirection: Axis.vertical,
                itemCount: _items.length,
                onPageChanged: _onPage,
                itemBuilder: (_, i) {
                  final s = _items[i];
                  final ep = s.episode!;
                  return EpisodeVideo(
                    key: ValueKey('${s.id}-${ep.id}'),
                    show: s,
                    episode: ep,
                    active: i == _index,
                    preload: i == _index + 1,
                    loop: true,
                    onUnlockTap: () => _unlock(s),
                    onLikeChanged: () => setState(() {}),
                    overlay: _FeedOverlay(show: s, episode: ep, onEpisodes: () => _episodes(s)),
                  );
                },
              ),
            ),
            if (_hint) const IgnorePointer(child: _SwipeHint()),
          ]);
        }),
      ),
    );
  }
}

class _FeedOverlay extends StatelessWidget {
  const _FeedOverlay({required this.show, required this.episode, required this.onEpisodes});
  final Show show;
  final Episode episode;
  final VoidCallback onEpisodes;
  @override
  Widget build(BuildContext context) => SafeArea(
        child: Stack(children: [
          Positioned(
            left: 20,
            right: 12,
            top: 12,
            child: Row(children: [
              const Wordmark(size: 20, color: Colors.white),
              const Spacer(),
              IconButton(
                onPressed: () => context.push('/search'),
                icon: const Icon(Icons.search_rounded, color: Colors.white),
                tooltip: 'Search',
              ),
              const CoinPill(onVideo: true),
            ]),
          ),
          Positioned(right: 12, bottom: 24, child: ActionRail(show: show, episode: episode, onEpisodes: onEpisodes)),
          Positioned(
            left: 20,
            right: 84,
            bottom: 24,
            child: ShowInfo(
              show: show,
              episode: episode,
              cta: WhitePill(
                label: 'Watch full series · ${show.episodeCount} EP',
                icon: Icons.smart_display_rounded,
                onTap: () => context.push('/play/${show.id}?ep=${episode.number}'),
              ),
            ),
          ),
        ]),
      );
}

class _SwipeHint extends StatefulWidget {
  const _SwipeHint();
  @override
  State<_SwipeHint> createState() => _SwipeHintState();
}

class _SwipeHintState extends State<_SwipeHint> with SingleTickerProviderStateMixin {
  late final _a = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200))..repeat(reverse: true);
  @override
  void dispose() {
    _a.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Container(
        color: Colors.black45,
        alignment: Alignment.center,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          AnimatedBuilder(
            animation: _a,
            builder: (_, _) => Transform.translate(
              offset: Offset(0, 20 - 40 * _a.value),
              child: const Icon(Icons.swipe_up_rounded, color: Colors.white, size: 56),
            ),
          ),
          const SizedBox(height: 12),
          Text('Swipe up for the next story', style: heading(18, color: Colors.white)),
        ]),
      );
}
