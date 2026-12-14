import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme.dart';
import '../../data/models.dart';
import '../../data/state.dart';
import '../../services/ads.dart';
import '../../services/prefs.dart';
import '../../widgets/common.dart';
import 'episode_video.dart';
import 'episodes_sheet.dart';
import 'overlays.dart';
import 'unlock_sheet.dart';

/// Series player: one episode per vertical page, auto-advances at the end.
class PlayerScreen extends ConsumerStatefulWidget {
  const PlayerScreen({super.key, required this.showId, this.startNumber = 1});
  final String showId;
  final int startNumber;
  @override
  ConsumerState<PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends ConsumerState<PlayerScreen> {
  PageController? _pages;
  int _index = 0;
  bool _handlingLock = false;

  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  }

  @override
  void dispose() {
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    _pages?.dispose();
    super.dispose();
  }

  Future<void> _onPage(Show show, int i) async {
    final prev = _index;
    setState(() => _index = i);
    final ep = show.episodes[i];
    if (i > prev) {
      final me = ref.read(meProvider).value;
      await Ads.I.maybeBetweenEpisodes(
        adsEnabled: !(me?.hasPlan ?? false),
        nextIsLocked: ep.isLocked,
        everyN: me?.cfgInt('interstitial_every_n', 1) ?? 1,
        skipAfterRewarded: me?.cfgBool('skip_interstitial_after_rewarded', true) ?? true,
      );
    }
    if (ep.access == Access.locked) await _handleLocked(show, ep);
  }

  Future<void> _handleLocked(Show show, Episode ep) async {
    if (_handlingLock || !mounted) return;
    _handlingLock = true;
    try {
      final me = ref.read(meProvider).value;
      // Viewer's own setting: spend coins automatically when they have enough.
      if (Prefs.I.autoUnlock && me != null && me.balance >= ep.price && me.capLeft > 0) {
        final err = await unlockWithCoins(ref, ep);
        if (!mounted) return;
        if (err == null) {
          toast(context, 'Episode ${ep.number} unlocked · −${ep.price} coins');
          setState(() {});
          return;
        }
      }
      final ok = await showUnlockSheet(context, ref, show, ep);
      if (ok && mounted) setState(() {});
    } finally {
      _handlingLock = false;
    }
  }

  void _next(Show show) {
    if (_index + 1 < show.episodes.length) {
      _pages?.nextPage(duration: const Duration(milliseconds: 350), curve: Curves.easeOutCubic);
    }
  }

  Future<void> _openEpisodes(Show show) async {
    final n = await showEpisodesSheet(context, show, current: show.episodes[_index].number);
    if (n != null) _pages?.jumpToPage(show.episodes.indexWhere((e) => e.number == n));
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(showProvider(widget.showId));
    return Theme(
      data: darkTheme,
      child: Scaffold(
        backgroundColor: Colors.black,
        body: async.when(
          loading: () => const Loading(),
          error: (_, _) => ErrorView(onRetry: () => ref.invalidate(showProvider(widget.showId))),
          data: (show) {
            if (show == null || show.episodes.isEmpty) {
              return EmptyState(
                icon: Icons.movie_filter_rounded,
                title: 'Not available',
                message: "This series isn't available right now.",
                action: 'Go back',
                onAction: () => context.pop(),
              );
            }
            if (_pages == null) {
              final start = show.episodes.indexWhere((e) => e.number == widget.startNumber);
              _index = start < 0 ? 0 : start;
              _pages = PageController(initialPage: _index);
              final first = show.episodes[_index];
              if (first.access == Access.locked) {
                WidgetsBinding.instance.addPostFrameCallback((_) => _handleLocked(show, first));
              }
            }
            return PageView.builder(
              controller: _pages,
              scrollDirection: Axis.vertical,
              itemCount: show.episodes.length,
              onPageChanged: (i) => _onPage(show, i),
              itemBuilder: (_, i) {
                final ep = show.episodes[i];
                return EpisodeVideo(
                  key: ValueKey(ep.id),
                  show: show,
                  episode: ep,
                  active: i == _index,
                  preload: (i - _index).abs() == 1,
                  scrubbable: true,
                  onEnded: () => _next(show),
                  onUnlockTap: () => _handleLocked(show, ep),
                  onLikeChanged: () => setState(() {}),
                  overlay: _PlayerOverlay(show: show, episode: ep, onEpisodes: () => _openEpisodes(show)),
                );
              },
            );
          },
        ),
      ),
    );
  }
}

class _PlayerOverlay extends StatelessWidget {
  const _PlayerOverlay({required this.show, required this.episode, required this.onEpisodes});
  final Show show;
  final Episode episode;
  final VoidCallback onEpisodes;
  @override
  Widget build(BuildContext context) => SafeArea(
        child: Stack(children: [
          Positioned(
            left: 4,
            right: 12,
            top: 4,
            child: Row(children: [
              IconButton(
                onPressed: () => context.pop(),
                icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
                tooltip: 'Back',
              ),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(show.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: heading(16, color: Colors.white)),
                  Text('EP ${episode.number} / ${show.episodes.length}', style: body(12, color: Colors.white70)),
                ]),
              ),
              const CoinPill(onVideo: true),
            ]),
          ),
          Positioned(right: 10, bottom: 60, child: ActionRail(show: show, episode: episode, onEpisodes: onEpisodes)),
          Positioned(left: 16, right: 84, bottom: 48, child: ShowInfo(show: show, episode: episode)),
        ]),
      );
}
