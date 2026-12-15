import 'dart:async';
import 'dart:ui' show ImageFilter;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:video_player/video_player.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../data/api.dart';
import '../../data/models.dart';
import '../../data/state.dart';
import '../../services/meta_events.dart';
import '../../services/playback_cache.dart';
import '../../widgets/common.dart';

/// One full-screen episode: video (or a locked cover), tap to pause, double tap to like,
/// progress saving. Used by the For You feed and the series player.
class EpisodeVideo extends ConsumerStatefulWidget {
  const EpisodeVideo({
    super.key,
    required this.show,
    required this.episode,
    required this.active,
    required this.preload,
    required this.overlay,
    this.onEnded,
    this.onUnlockTap,
    this.onLikeChanged,
    this.scrubbable = false,
    this.loop = false,
  });

  final Show show;
  final Episode episode;

  /// The page the viewer is looking at: plays.
  final bool active;

  /// A neighbouring page: loads in the background, never plays.
  final bool preload;
  final Widget overlay;
  final VoidCallback? onEnded;
  final VoidCallback? onUnlockTap;
  final VoidCallback? onLikeChanged;
  final bool scrubbable;
  final bool loop;

  @override
  ConsumerState<EpisodeVideo> createState() => _EpisodeVideoState();
}

class _EpisodeVideoState extends ConsumerState<EpisodeVideo> with WidgetsBindingObserver {
  VideoPlayerController? _c;
  String? _error;
  bool _loading = false;
  bool _userPaused = false;
  bool _ended = false;
  bool _startLogged = false;
  bool _heart = false;
  Timer? _saveTimer;
  int _lastSaved = -1;

  Episode get ep => widget.episode;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _sync();
  }

  @override
  void didUpdateWidget(covariant EpisodeVideo old) {
    super.didUpdateWidget(old);
    if (old.episode.id != ep.id) {
      _dispose();
      _startLogged = false;
      _ended = false;
    }
    _sync();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s != AppLifecycleState.resumed) {
      _c?.pause();
      _saveProgress();
    } else if (widget.active && !_userPaused) {
      _c?.play();
    }
  }

  void _sync() {
    final want = (widget.active || widget.preload) && ep.canPlay;
    if (want && _c == null && !_loading) _load();
    if (!want && _c != null && !widget.preload) _dispose();
    final c = _c;
    if (c != null && c.value.isInitialized) {
      if (widget.active && !_userPaused && !_ended) {
        c.play();
        WakelockPlus.enable();
        _logStart();
      } else {
        c.pause();
      }
    }
    _saveTimer?.cancel();
    if (widget.active) _saveTimer = Timer.periodic(const Duration(seconds: 10), (_) => _saveProgress());
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final api = ref.read(apiProvider);
      final pb = await PlaybackCache.I.get(api, ep.id);
      final c = VideoPlayerController.networkUrl(Uri.parse(pb.hlsUrl), formatHint: VideoFormat.hls);
      await c.initialize();
      await c.setLooping(widget.loop);
      if (!mounted) {
        c.dispose();
        return;
      }
      c.addListener(_onTick);
      setState(() => _c = c);
      _sync();
    } on LockedException {
      ep.access = Access.locked;
      if (mounted) setState(() {});
    } on NotReadyException {
      if (mounted) setState(() => _error = 'This episode is still processing.');
    } catch (_) {
      if (mounted) setState(() => _error = "Couldn't play this episode.");
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _onTick() {
    final c = _c;
    if (c == null || !c.value.isInitialized) return;
    final v = c.value;
    if (!widget.loop && !_ended && v.duration > Duration.zero && v.position >= v.duration - const Duration(milliseconds: 300)) {
      _ended = true;
      _saveProgress(completed: true);
      widget.onEnded?.call();
    }
    if (mounted) setState(() {});
  }

  void _logStart() {
    if (_startLogged || !ep.canPlay) return;
    _startLogged = true;
    // Access is not locked, so this only records the view; it never charges coins.
    ref.read(apiProvider).startEpisode(ep.id, charge: true).ignore();
    MetaEvents.watched(widget.show.id, ep.number).ignore();
  }

  void _saveProgress({bool completed = false}) {
    final c = _c;
    if (c == null || !c.value.isInitialized) return;
    final sec = c.value.position.inSeconds;
    if (!completed && (sec == _lastSaved || sec < 2)) return;
    _lastSaved = sec;
    final done = completed || (c.value.duration.inSeconds > 0 && sec >= c.value.duration.inSeconds * 0.92);
    ref.read(apiProvider).saveProgress(ep.id, sec, completed: done).ignore();
  }

  void _dispose() {
    _saveProgress();
    _saveTimer?.cancel();
    final c = _c;
    _c = null;
    c?.removeListener(_onTick);
    c?.dispose();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _dispose();
    WakelockPlus.disable();
    super.dispose();
  }

  void _togglePause() {
    final c = _c;
    if (c == null || !c.value.isInitialized) return;
    setState(() => _userPaused = c.value.isPlaying);
    c.value.isPlaying ? c.pause() : c.play();
  }

  Future<void> _doubleTapLike() async {
    setState(() => _heart = true);
    Future<void>.delayed(const Duration(milliseconds: 700), () => mounted ? setState(() => _heart = false) : null);
    if (!ep.liked) {
      ep.liked = true;
      ep.likeCount++;
      widget.onLikeChanged?.call();
      ref.read(apiProvider).toggleLike(ep.id).ignore();
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = _c;
    final ready = c != null && c.value.isInitialized;
    final dur = ready ? c.value.duration : Duration.zero;
    final pos = ready ? c.value.position : Duration.zero;
    final progress = dur.inMilliseconds == 0 ? 0.0 : pos.inMilliseconds / dur.inMilliseconds;

    return ColoredBox(
      color: Colors.black,
      child: Stack(fit: StackFit.expand, children: [
        // Cover art under the video while it loads.
        NetImage(ep.thumbnailUrl ?? widget.show.posterUrl, title: null),
        if (ready)
          Center(
            child: AspectRatio(aspectRatio: c.value.aspectRatio, child: VideoPlayer(c)),
          ),
        // Readability gradients at top and bottom.
        const IgnorePointer(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0x99000000), Color(0x00000000), Color(0x00000000), Color(0xEB000000)],
                stops: [0, 0.18, 0.55, 1],
              ),
            ),
          ),
        ),
        GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTap: ep.canPlay ? _togglePause : widget.onUnlockTap,
          onDoubleTap: ep.canPlay ? _doubleTapLike : null,
        ),
        if (ep.access == Access.locked) _LockedCover(show: widget.show, episode: ep, onTap: widget.onUnlockTap),
        if (ep.canPlay && (_loading || (!ready && _error == null)))
          const Center(child: SizedBox(width: 30, height: 30, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))),
        if (_error != null)
          Center(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text(_error!, style: body(14, color: Colors.white)),
              const SizedBox(height: 12),
              SizedBox(
                width: 160,
                child: OutlinedButton(
                  onPressed: () {
                    PlaybackCache.I.forget(ep.id);
                    _load();
                  },
                  child: const Text('Retry'),
                ),
              ),
            ]),
          ),
        if (ready && _userPaused)
          IgnorePointer(
            child: Center(
              child: Container(
                width: 76,
                height: 76,
                decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.45), shape: BoxShape.circle),
                child: const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 46),
              ),
            ),
          ),
        IgnorePointer(
          child: Center(
            child: AnimatedScale(
              scale: _heart ? 1.15 : 0.4,
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutBack,
              child: AnimatedOpacity(
                opacity: _heart ? 1 : 0,
                duration: const Duration(milliseconds: 220),
                child: const Icon(Icons.favorite_rounded, color: Color(0xFFE3243B), size: 110),
              ),
            ),
          ),
        ),
        widget.overlay,
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: widget.scrubbable && ready
              ? _Scrubber(controller: c, position: pos, duration: dur)
              : LinearProgressIndicator(
                  value: progress.clamp(0, 1),
                  minHeight: 3,
                  color: Palette.dark.primary,
                  backgroundColor: Colors.white.withValues(alpha: 0.18),
                ),
        ),
      ]),
    );
  }
}

class _Scrubber extends StatelessWidget {
  const _Scrubber({required this.controller, required this.position, required this.duration});
  final VideoPlayerController controller;
  final Duration position, duration;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
        child: Row(children: [
          Text(mmss(position), style: body(11, color: Colors.white70)),
          Expanded(
            child: SliderTheme(
              data: SliderTheme.of(context).copyWith(
                trackHeight: 3,
                thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
                overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
                activeTrackColor: Palette.dark.primary,
                thumbColor: Colors.white,
                inactiveTrackColor: Colors.white24,
              ),
              child: Slider(
                value: position.inMilliseconds.clamp(0, duration.inMilliseconds).toDouble(),
                max: duration.inMilliseconds.toDouble().clamp(1, double.infinity),
                onChanged: (v) => controller.seekTo(Duration(milliseconds: v.round())),
              ),
            ),
          ),
          Text(mmss(duration), style: body(11, color: Colors.white70)),
        ]),
      );
}

class _LockedCover extends StatelessWidget {
  const _LockedCover({required this.show, required this.episode, this.onTap});
  final Show show;
  final Episode episode;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) {
    const p = Palette.dark;
    return GestureDetector(
      onTap: onTap,
      child: ClipRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: Container(
            color: const Color(0x99000000),
            alignment: Alignment.center,
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(color: p.primary.withValues(alpha: 0.25), shape: BoxShape.circle),
                child: const Icon(Icons.lock_rounded, color: Colors.white, size: 30),
              ),
              const SizedBox(height: 14),
              Text('Episode ${episode.number} is locked', style: heading(20, color: Colors.white)),
              const SizedBox(height: 6),
              Text('Unlock once, watch it any time', style: body(13, color: p.muted)),
              const SizedBox(height: 18),
              SizedBox(
                width: 200,
                child: FilledButton.icon(
                  onPressed: onTap,
                  icon: const Icon(Icons.lock_open_rounded, size: 18),
                  label: const Text('Unlock'),
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}
