import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme.dart';
import '../../data/models.dart';
import '../../data/state.dart';
import '../../services/ads.dart';
import '../../widgets/common.dart';

/// The lock popup. Returns true when the episode is now open.
/// Coins are only ever spent by the server (start_episode with charge = true).
Future<bool> showUnlockSheet(BuildContext context, WidgetRef ref, Show show, Episode ep) async {
  ref.read(apiProvider).log('paywall_view', showId: show.id, episodeId: ep.id).ignore();
  final ok = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useRootNavigator: true,
    // The player is always dark, so its sheets are too, whatever the app theme.
    backgroundColor: Palette.dark.surface1,
    builder: (_) => Theme(data: darkTheme, child: _UnlockSheet(show: show, ep: ep)),
  );
  return ok == true;
}

/// Spend coins on one episode. Returns null on success, or a message.
Future<String?> unlockWithCoins(WidgetRef ref, Episode ep) async {
  final gate = await ref.read(apiProvider).startEpisode(ep.id, charge: true);
  await ref.read(meProvider.notifier).refresh();
  if (gate.ok) {
    ep.access = gate.method == 'plan' ? Access.plan : Access.unlocked;
    return null;
  }
  return switch (gate.reason) {
    'cap_reached' => "You've used all your unlocks for this month.",
    'no_coins' => "You don't have enough coins yet.",
    _ => "Couldn't unlock this episode. Try again.",
  };
}

class _UnlockSheet extends ConsumerStatefulWidget {
  const _UnlockSheet({required this.show, required this.ep});
  final Show show;
  final Episode ep;
  @override
  ConsumerState<_UnlockSheet> createState() => _UnlockSheetState();
}

class _UnlockSheetState extends ConsumerState<_UnlockSheet> {
  bool _busy = false;
  String? _status;

  Future<void> _spend() async {
    setState(() {
      _busy = true;
      _status = 'Unlocking…';
    });
    final err = await unlockWithCoins(ref, widget.ep);
    if (!mounted) return;
    if (err == null) {
      Navigator.of(context).pop(true);
    } else {
      setState(() {
        _busy = false;
        _status = err;
      });
    }
  }

  Future<void> _watchAd() async {
    final before = ref.read(meProvider).value?.balance ?? 0;
    ref.read(apiProvider).log('rewarded_ad_start', showId: widget.show.id, episodeId: widget.ep.id).ignore();
    setState(() {
      _busy = true;
      _status = 'Loading the ad…';
    });
    final earned = await Ads.I.showRewarded();
    if (!mounted) return;
    if (!earned) {
      setState(() {
        _busy = false;
        _status = Ads.I.rewardedReady ? 'Watch the whole ad to get the coins.' : 'No ad is ready right now. Try again in a minute.';
      });
      return;
    }
    ref.read(apiProvider).log('rewarded_ad_done').ignore();
    setState(() => _status = 'Adding your coins…');
    // Google tells our server about the reward; wait for the coins to arrive.
    final me = await ref.read(meProvider.notifier).waitFor((m) => m.balance > before);
    if (!mounted) return;
    if (me == null) {
      setState(() {
        _busy = false;
        _status = 'Your coins are on the way. Check again in a moment.';
      });
      return;
    }
    if (me.balance >= widget.ep.price && me.capLeft > 0) {
      await _spend();
    } else {
      setState(() {
        _busy = false;
        _status = '+${me.coinsPerAd} coins added.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final me = ref.watch(meProvider).value;
    final balance = me?.balance ?? 0;
    final capLeft = me?.capLeft ?? 0;
    final capLimit = me?.capLimit ?? 10;
    final price = widget.ep.price;
    final capReached = capLeft <= 0;
    final canSpend = !capReached && balance >= price;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Expanded(child: Text('Episode ${widget.ep.number} is locked', style: heading(22, color: p.text))),
            Pill(text: '$balance coins', icon: Icons.bolt_rounded, color: p.accent.withValues(alpha: 0.15), textColor: p.accent),
          ]),
          const SizedBox(height: 4),
          Text(widget.show.title, style: body(13, color: p.muted)),
          const SizedBox(height: 18),
          Panel(
            padding: const EdgeInsets.all(18),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              if (capReached) ...[
                Text("You've used all $capLimit unlocks this month", style: heading(16, color: p.text)),
                const SizedBox(height: 6),
                Text('Your unlocks come back in ${me?.capResetsInDays ?? 0} days, on the 1st. A pass opens every episode right now.',
                    style: body(13, color: p.muted, height: 1.45)),
              ] else if (canSpend) ...[
                Row(children: [
                  Expanded(child: Text('Unlock with coins', style: heading(16, color: p.text))),
                  Text('$price coins', style: heading(16, color: p.accent)),
                ]),
                const SizedBox(height: 14),
                FilledButton(onPressed: _busy ? null : _spend, child: Text('Unlock for $price coins')),
              ] else ...[
                Row(children: [
                  Expanded(child: Text('Watch one ad, unlock this episode', style: heading(16, color: p.text))),
                  Text('+${me?.coinsPerAd ?? 20}', style: heading(16, color: p.accent)),
                ]),
                const SizedBox(height: 14),
                FilledButton.icon(
                  onPressed: _busy ? null : _watchAd,
                  icon: const Icon(Icons.play_circle_fill_rounded, size: 20),
                  label: const Text('Watch ad to unlock'),
                ),
              ],
              if (!capReached) ...[
                const SizedBox(height: 12),
                Text('$capLeft of $capLimit unlocks left this month. An episode costs $price coins.',
                    textAlign: TextAlign.center, style: body(12, color: p.faint)),
              ],
              if (_status != null) ...[
                const SizedBox(height: 10),
                Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  if (_busy) ...[
                    SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: p.accent)),
                    const SizedBox(width: 8),
                  ],
                  Flexible(child: Text(_status!, textAlign: TextAlign.center, style: body(13, weight: FontWeight.w600, color: p.accent))),
                ]),
              ],
            ]),
          ),
          if (me?.hasPlan != true) ...[
            const SizedBox(height: 18),
            Row(children: [
              Expanded(child: Divider(color: p.line)),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Text('or watch everything, no ads', style: body(12, color: p.faint)),
              ),
              Expanded(child: Divider(color: p.line)),
            ]),
            const SizedBox(height: 14),
            OutlinedButton.icon(
              onPressed: _busy
                  ? null
                  : () {
                      Navigator.of(context).pop(false);
                      context.push('/plans');
                    },
              icon: Icon(Icons.workspace_premium_rounded, color: p.accent, size: 20),
              label: const Text('Get a pass'),
            ),
          ],
          const SizedBox(height: 6),
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text('Not now', style: body(14, color: p.muted))),
        ]),
      ),
    );
  }
}
