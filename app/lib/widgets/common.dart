import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../core/theme.dart';
import '../data/models.dart';
import '../data/state.dart';

/// Lower-case "cliffhang" wordmark with a mint dot, as in the approved design.
class Wordmark extends StatelessWidget {
  const Wordmark({super.key, this.size = 20, this.color});
  final double size;
  final Color? color;
  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.end, children: [
        Text('cliffhang', style: heading(size, color: color ?? context.pal.text)),
        Container(
          width: size * 0.28,
          height: size * 0.28,
          margin: EdgeInsets.only(left: size * 0.08, bottom: size * 0.18),
          decoration: BoxDecoration(color: context.pal.accent, shape: BoxShape.circle),
        ),
      ]);
}

class CoinIcon extends StatelessWidget {
  const CoinIcon({super.key, this.size = 18});
  final double size;
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(shape: BoxShape.circle, color: p.accent, border: Border.all(color: p.onAccent.withValues(alpha: 0.25), width: size * 0.08)),
      alignment: Alignment.center,
      child: Icon(Icons.bolt_rounded, size: size * 0.7, color: p.onAccent),
    );
  }
}

/// Live coin balance. Taps through to Rewards. [onVideo] uses a glass style over video.
class CoinPill extends ConsumerWidget {
  const CoinPill({super.key, this.onVideo = false});
  final bool onVideo;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.pal;
    final me = ref.watch(meProvider).value;
    return Semantics(
      button: true,
      label: '${me?.balance ?? 0} coins',
      child: GestureDetector(
        onTap: () => context.go('/rewards'),
        child: Container(
          height: 34,
          padding: const EdgeInsets.fromLTRB(5, 0, 12, 0),
          decoration: BoxDecoration(
            color: onVideo ? Colors.black.withValues(alpha: 0.35) : p.surface2,
            borderRadius: BorderRadius.circular(40),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            const CoinIcon(size: 24),
            const SizedBox(width: 6),
            TweenAnimationBuilder<int>(
              tween: IntTween(begin: 0, end: me?.balance ?? 0),
              duration: const Duration(milliseconds: 700),
              curve: Curves.easeOutCubic,
              builder: (_, v, _) => Text('$v', style: heading(14, color: onVideo ? Colors.white : p.text)),
            ),
            if (me?.hasPlan == true) ...[
              const SizedBox(width: 6),
              Icon(Icons.workspace_premium_rounded, size: 16, color: p.accent),
            ],
          ]),
        ),
      ),
    );
  }
}

/// Network image with a soft placeholder that matches the theme.
class NetImage extends StatelessWidget {
  const NetImage(this.url, {super.key, this.fit = BoxFit.cover, this.radius = 0, this.title});
  final String? url;
  final BoxFit fit;
  final double radius;

  /// Shown on the placeholder when there is no artwork yet.
  final String? title;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final placeholder = Container(
      decoration: BoxDecoration(gradient: p.heroGradient),
      alignment: Alignment.center,
      padding: const EdgeInsets.all(10),
      child: title == null
          ? Icon(Icons.movie_filter_rounded, color: Colors.white.withValues(alpha: 0.35), size: 28)
          : Text(title!, textAlign: TextAlign.center, maxLines: 3, style: heading(14, color: Colors.white)),
    );
    final img = (url == null || url!.isEmpty)
        ? placeholder
        : CachedNetworkImage(
            imageUrl: url!,
            fit: fit,
            fadeInDuration: const Duration(milliseconds: 250),
            placeholder: (_, _) => Container(color: p.surface2),
            errorWidget: (_, _, _) => placeholder,
          );
    return radius == 0 ? img : ClipRRect(borderRadius: BorderRadius.circular(radius), child: img);
  }
}

/// 2:3 poster card used across Discover, My List and search.
class PosterCard extends StatelessWidget {
  const PosterCard({super.key, required this.show, this.width = 120, this.rank, this.progress, this.showMeta = true});
  final Show show;
  final double width;
  final int? rank;
  final double? progress;
  final bool showMeta;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final poster = AspectRatio(
      aspectRatio: 2 / 3,
      child: Stack(fit: StackFit.expand, children: [
        NetImage(show.posterUrl, radius: 16, title: show.title),
        Positioned(left: 8, top: 8, child: Pill(text: '${show.episodeCount} EP', dark: true)),
        if (progress != null)
          Positioned(
            left: 8,
            right: 8,
            bottom: 8,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: progress!.clamp(0.02, 1),
                minHeight: 4,
                color: p.accent,
                backgroundColor: Colors.white.withValues(alpha: 0.25),
              ),
            ),
          ),
      ]),
    );
    final card = SizedBox(
      width: width,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
        poster,
        if (showMeta) ...[
          const SizedBox(height: 8),
          Text(show.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: body(13, weight: FontWeight.w600, color: p.text)),
          const SizedBox(height: 2),
          if (show.resumeNumber != null)
            Text('Continue · EP ${show.resumeNumber}', style: body(11, weight: FontWeight.w600, color: p.isDark ? p.accent : p.primary))
          else
            Text(show.genres.isEmpty ? show.ageRating : show.genres.take(2).join(' · '),
                maxLines: 1, overflow: TextOverflow.ellipsis, style: body(11, color: p.faint)),
        ],
      ]),
    );
    final tappable = Semantics(
      button: true,
      label: show.title,
      child: GestureDetector(onTap: () => context.push('/show/${show.id}'), behavior: HitTestBehavior.opaque, child: card),
    );
    if (rank == null) return tappable;
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SizedBox(
        width: 34,
        child: Text('$rank', style: heading(40, color: p.isDark ? p.accent : p.primary, height: 1.05)),
      ),
      tappable,
    ]);
  }
}

/// Small rounded label. [dark] = glass style on top of artwork.
class Pill extends StatelessWidget {
  const Pill({super.key, required this.text, this.dark = false, this.color, this.textColor, this.icon});
  final String text;
  final bool dark;
  final Color? color;
  final Color? textColor;
  final IconData? icon;
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final fg = textColor ?? (dark ? Colors.white : p.text);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: color ?? (dark ? Colors.black.withValues(alpha: 0.55) : p.surface2),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (icon != null) ...[Icon(icon, size: 12, color: fg), const SizedBox(width: 4)],
        Text(text, style: body(11, weight: FontWeight.w600, color: fg)),
      ]),
    );
  }
}

class GenreChip extends StatelessWidget {
  const GenreChip(this.label, {super.key, this.onTap, this.selected = false, this.onVideo = false});
  final String label;
  final VoidCallback? onTap;
  final bool selected;
  final bool onVideo;
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final bg = selected ? p.accent : (onVideo ? Colors.white.withValues(alpha: 0.16) : p.surface2);
    final fg = selected ? p.onAccent : (onVideo ? Colors.white : p.text);
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(99)),
        child: Text(label, style: body(12, weight: FontWeight.w600, color: fg)),
      ),
    );
  }
}

class SectionHeader extends StatelessWidget {
  const SectionHeader(this.title, {super.key, this.action, this.onAction, this.subtitle, this.flush = false});
  final String title;

  /// True when the parent already adds the page's side padding.
  final bool flush;
  final String? subtitle;
  final String? action;
  final VoidCallback? onAction;
  @override
  Widget build(BuildContext context) => Padding(
        padding: flush ? const EdgeInsets.fromLTRB(4, 24, 0, 8) : const EdgeInsets.fromLTRB(20, 24, 12, 12),
        child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: heading(18, color: context.pal.text)),
              if (subtitle != null) ...[
                const SizedBox(height: 2),
                Text(subtitle!, style: body(12, color: context.pal.faint)),
              ],
            ]),
          ),
          if (action != null)
            TextButton(onPressed: onAction, style: TextButton.styleFrom(visualDensity: VisualDensity.compact), child: Text(action!)),
        ]),
      );
}

/// Rounded panel used for every grouped block of content.
class Panel extends StatelessWidget {
  const Panel({super.key, required this.child, this.padding = const EdgeInsets.all(16), this.margin, this.gradient, this.onTap});
  final Widget child;
  final EdgeInsets padding;
  final EdgeInsets? margin;
  final Gradient? gradient;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Padding(
      padding: margin ?? EdgeInsets.zero,
      child: Material(
        color: gradient == null ? p.surface1 : Colors.transparent,
        borderRadius: BorderRadius.circular(22),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Ink(
            decoration: BoxDecoration(
              gradient: gradient,
              borderRadius: BorderRadius.circular(22),
              border: gradient == null && !p.isDark ? Border.all(color: p.line) : null,
            ),
            padding: padding,
            child: child,
          ),
        ),
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.icon, required this.title, required this.message, this.action, this.onAction});
  final IconData icon;
  final String title;
  final String message;
  final String? action;
  final VoidCallback? onAction;
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 76,
            height: 76,
            decoration: BoxDecoration(color: p.surface2, shape: BoxShape.circle),
            child: Icon(icon, color: p.isDark ? p.accent : p.primary, size: 34),
          ),
          const SizedBox(height: 18),
          Text(title, style: heading(18, color: p.text), textAlign: TextAlign.center),
          const SizedBox(height: 8),
          Text(message, style: body(14, color: p.muted, height: 1.5), textAlign: TextAlign.center),
          if (action != null) ...[
            const SizedBox(height: 22),
            SizedBox(width: 220, child: FilledButton(onPressed: onAction, child: Text(action!))),
          ],
        ]),
      ),
    );
  }
}

class ErrorView extends StatelessWidget {
  const ErrorView({super.key, required this.onRetry, this.message});
  final VoidCallback onRetry;
  final String? message;
  @override
  Widget build(BuildContext context) => EmptyState(
        icon: Icons.wifi_off_rounded,
        title: "Couldn't load this",
        message: message ?? 'Check your internet connection and try again.',
        action: 'Try again',
        onAction: onRetry,
      );
}

class Loading extends StatelessWidget {
  const Loading({super.key});
  @override
  Widget build(BuildContext context) => const Center(child: SizedBox(width: 26, height: 26, child: CircularProgressIndicator(strokeWidth: 2.5)));
}

/// Grey shimmer-free skeleton block for loading rows.
class Skeleton extends StatelessWidget {
  const Skeleton({super.key, this.width, this.height, this.radius = 16});
  final double? width, height;
  final double radius;
  @override
  Widget build(BuildContext context) => Container(
        width: width,
        height: height,
        decoration: BoxDecoration(color: context.pal.surface2, borderRadius: BorderRadius.circular(radius)),
      );
}

void toast(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message), duration: const Duration(seconds: 3)));
}
