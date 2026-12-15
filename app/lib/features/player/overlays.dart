import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/config.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../data/models.dart';
import '../../data/state.dart';
import '../../widgets/common.dart';

/// Glass round button used on the right-hand rail over video.
class RailButton extends StatelessWidget {
  const RailButton({super.key, required this.icon, required this.label, this.onTap, this.color, this.semantic});
  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final Color? color;
  final String? semantic;
  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: semantic ?? label,
        child: GestureDetector(
          onTap: onTap,
          behavior: HitTestBehavior.opaque,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(color: const Color(0x990B0B0D), borderRadius: BorderRadius.circular(14)),
                child: Icon(icon, color: color ?? Colors.white, size: 24),
              ),
              const SizedBox(height: 4),
              Text(label, style: body(11, weight: FontWeight.w600, color: Colors.white)),
            ]),
          ),
        ),
      );
}

/// Like · Save · Episodes · Share
class ActionRail extends ConsumerStatefulWidget {
  const ActionRail({super.key, required this.show, required this.episode, required this.onEpisodes});
  final Show show;
  final Episode episode;
  final VoidCallback onEpisodes;
  @override
  ConsumerState<ActionRail> createState() => _ActionRailState();
}

class _ActionRailState extends ConsumerState<ActionRail> {
  Future<void> _like() async {
    final ep = widget.episode;
    setState(() {
      ep.liked = !ep.liked;
      ep.likeCount += ep.liked ? 1 : -1;
    });
    try {
      final r = await ref.read(apiProvider).toggleLike(ep.id);
      if (mounted) {
        setState(() {
          ep.liked = r['liked'] == true;
          ep.likeCount = (r['like_count'] as num?)?.toInt() ?? ep.likeCount;
        });
      }
    } catch (_) {}
  }

  Future<void> _save() async {
    final s = widget.show;
    setState(() => s.bookmarked = !s.bookmarked);
    try {
      final on = await ref.read(apiProvider).toggleBookmark(s.id);
      if (mounted) {
        setState(() => s.bookmarked = on);
        toast(context, on ? 'Saved to My List' : 'Removed from My List');
      }
      ref.invalidate(myListProvider);
    } catch (_) {}
  }

  Future<void> _share() async {
    ref.read(apiProvider).log('share', showId: widget.show.id, episodeId: widget.episode.id).ignore();
    await SharePlus.instance.share(ShareParams(
      text: 'Watching "${widget.show.title}" on Cliffhang, original Hindi short dramas. ${AppConfig.shareBaseUrl}',
    ));
  }

  @override
  Widget build(BuildContext context) {
    final ep = widget.episode;
    return Column(mainAxisSize: MainAxisSize.min, children: [
      RailButton(
        icon: ep.liked ? Icons.favorite_rounded : Icons.favorite_border_rounded,
        color: ep.liked ? const Color(0xFFE3243B) : null,
        label: ep.likeCount == 0 ? 'Like' : compactCount(ep.likeCount),
        semantic: ep.liked ? 'Unlike' : 'Like',
        onTap: _like,
      ),
      RailButton(
        icon: widget.show.bookmarked ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
        color: widget.show.bookmarked ? Palette.dark.accent : null,
        label: widget.show.bookmarked ? 'Saved' : 'Save',
        onTap: _save,
      ),
      RailButton(icon: Icons.grid_view_rounded, label: 'Episodes', onTap: widget.onEpisodes),
      RailButton(icon: Icons.ios_share_rounded, label: 'Share', onTap: _share),
    ]);
  }
}

/// Bottom-left information block: chips, title, synopsis.
class ShowInfo extends StatefulWidget {
  const ShowInfo({super.key, required this.show, required this.episode, this.cta});
  final Show show;
  final Episode episode;
  final Widget? cta;
  @override
  State<ShowInfo> createState() => _ShowInfoState();
}

class _ShowInfoState extends State<ShowInfo> {
  bool _open = false;
  @override
  Widget build(BuildContext context) {
    final s = widget.show;
    final ep = widget.episode;
    final status = switch (ep.access) {
      Access.free => 'Free',
      Access.plan => 'Pass',
      Access.unlocked => 'Unlocked',
      Access.locked => 'Locked',
    };
    return Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
      Wrap(spacing: 8, runSpacing: 6, children: [
        GenreChip(s.genres.isNotEmpty ? s.genres.first : 'Hindi', selected: true),
        GenreChip('Episode ${ep.number} · $status', onVideo: true),
      ]),
      const SizedBox(height: 10),
      Text(s.title.toUpperCase(), maxLines: 2, overflow: TextOverflow.ellipsis, style: display(38, color: Colors.white)),
      if (s.synopsis.isNotEmpty) ...[
        const SizedBox(height: 6),
        GestureDetector(
          onTap: () => setState(() => _open = !_open),
          child: AnimatedSize(
            duration: const Duration(milliseconds: 200),
            alignment: Alignment.topLeft,
            child: Text(
              s.synopsis,
              maxLines: _open ? 8 : 2,
              overflow: TextOverflow.ellipsis,
              style: body(14, color: const Color(0xFFE4E4EA), height: 1.45),
            ),
          ),
        ),
      ],
      if (widget.cta != null) ...[const SizedBox(height: 12), widget.cta!],
    ]);
  }
}

/// White pill "Watch full series" button from the approved design.
class WhitePill extends StatelessWidget {
  const WhitePill({super.key, required this.label, required this.icon, required this.onTap});
  final String label;
  final IconData icon;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Material(
        color: Colors.white,
        shape: const StadiumBorder(),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(icon, size: 18, color: const Color(0xFF0B0B0D)),
              const SizedBox(width: 8),
              Text(label, style: body(14, weight: FontWeight.w600, color: const Color(0xFF0B0B0D))),
            ]),
          ),
        ),
      );
}
