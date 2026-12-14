import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../data/models.dart';
import '../../data/state.dart';
import '../../services/ads.dart';
import '../../widgets/common.dart';

/// Rewards: balance, 7-day check-in, rewarded ads, monthly unlock meter, recent coin history.
class RewardsScreen extends ConsumerStatefulWidget {
  const RewardsScreen({super.key});
  @override
  ConsumerState<RewardsScreen> createState() => _RewardsScreenState();
}

class _RewardsScreenState extends ConsumerState<RewardsScreen> {
  bool _claiming = false;
  bool _adBusy = false;

  Future<void> _claim() async {
    setState(() => _claiming = true);
    try {
      final r = await ref.read(apiProvider).claimCheckin();
      await ref.read(meProvider.notifier).refresh();
      ref.invalidate(coinHistoryProvider);
      if (!mounted) return;
      if (r['status'] == 'ok') {
        _celebrate(r['coins'] as int? ?? 0, r['day'] as int? ?? 1);
      } else {
        toast(context, "You've already checked in today. Come back tomorrow!");
      }
    } catch (_) {
      if (mounted) toast(context, "Couldn't check in. Try again.");
    } finally {
      if (mounted) setState(() => _claiming = false);
    }
  }

  Future<void> _watchAd() async {
    final before = ref.read(meProvider).value?.balance ?? 0;
    setState(() => _adBusy = true);
    ref.read(apiProvider).log('rewarded_ad_start').ignore();
    final earned = await Ads.I.showRewarded();
    if (!mounted) return;
    if (!earned) {
      setState(() => _adBusy = false);
      toast(context, Ads.I.rewardedReady ? 'Watch the whole ad to get the coins.' : 'No ad is ready right now. Try again in a minute.');
      return;
    }
    ref.read(apiProvider).log('rewarded_ad_done').ignore();
    toast(context, 'Adding your coins…');
    final me = await ref.read(meProvider.notifier).waitFor((m) => m.balance > before);
    ref.invalidate(coinHistoryProvider);
    if (!mounted) return;
    setState(() => _adBusy = false);
    toast(context, me == null ? 'Your coins are on the way. Check again in a moment.' : '+${me.coinsPerAd} coins added');
  }

  void _celebrate(int coins, int day) {
    final p = context.pal;
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        contentPadding: const EdgeInsets.fromLTRB(24, 28, 24, 8),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          const CoinIcon(size: 64),
          const SizedBox(height: 16),
          Text('+$coins coins', style: heading(28, color: p.text)),
          const SizedBox(height: 6),
          Text(day == 7 ? 'Day 7 bonus! Your streak starts again tomorrow.' : 'Day $day done. Come back tomorrow for day ${day + 1}.',
              textAlign: TextAlign.center, style: body(14, color: p.muted, height: 1.45)),
        ]),
        actions: [SizedBox(width: double.infinity, child: FilledButton(onPressed: () => Navigator.pop(ctx), child: const Text('Nice')))],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final async = ref.watch(meProvider);
    return Scaffold(
      appBar: AppBar(title: Text('Rewards', style: heading(26, color: p.text)), toolbarHeight: 64),
      body: async.when(
        loading: () => const Loading(),
        error: (_, _) => ErrorView(onRetry: () => ref.read(meProvider.notifier).refresh()),
        data: (me) => RefreshIndicator(
          onRefresh: () async {
            await ref.read(meProvider.notifier).refresh();
            ref.invalidate(coinHistoryProvider);
          },
          child: ListView(padding: const EdgeInsets.fromLTRB(20, 4, 20, 32), children: [
            _Balance(me: me),
            const SizedBox(height: 16),
            _Checkin(me: me, busy: _claiming, onClaim: _claim),
            const SizedBox(height: 16),
            Panel(
              child: Row(children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(color: p.primary.withValues(alpha: 0.16), borderRadius: BorderRadius.circular(16)),
                  child: Icon(Icons.smart_display_rounded, color: p.primaryHi),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('Watch an ad', style: heading(15, color: p.text)),
                    const SizedBox(height: 2),
                    Text('${me.coinsPerAd} coins, every time', style: body(12, color: p.muted)),
                  ]),
                ),
                SizedBox(
                  width: 96,
                  child: FilledButton(
                    onPressed: _adBusy ? null : _watchAd,
                    style: FilledButton.styleFrom(minimumSize: const Size(96, 42)),
                    child: _adBusy
                        ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                        : Text('+${me.coinsPerAd}'),
                  ),
                ),
              ]),
            ),
            const SizedBox(height: 16),
            _CapMeter(me: me),
            const SizedBox(height: 8),
            SectionHeader('Coin history', flush: true, action: 'See all', onAction: () => context.push('/coins')),
            const _RecentHistory(),
            const SizedBox(height: 16),
            Panel(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('How coins work', style: heading(15, color: p.text)),
                const SizedBox(height: 10),
                for (final line in [
                  'Coins are earned, never sold. Check in daily or watch an ad.',
                  'A locked episode costs ${me.cfgInt('episode_price', 20)} coins. Once unlocked, it stays yours.',
                  'You can unlock up to ${me.capLimit} episodes a month with coins. A pass removes the limit.',
                ])
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Padding(padding: const EdgeInsets.only(top: 6), child: Icon(Icons.circle, size: 6, color: p.accent)),
                      const SizedBox(width: 10),
                      Expanded(child: Text(line, style: body(13, color: p.muted, height: 1.45))),
                    ]),
                  ),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}

class _Balance extends StatelessWidget {
  const _Balance({required this.me});
  final Me me;
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Panel(
      gradient: p.heroGradient,
      padding: const EdgeInsets.all(22),
      child: Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Your coins', style: body(13, weight: FontWeight.w600, color: Colors.white70)),
            const SizedBox(height: 6),
            TweenAnimationBuilder<int>(
              tween: IntTween(begin: 0, end: me.balance),
              duration: const Duration(milliseconds: 800),
              curve: Curves.easeOutCubic,
              builder: (_, v, _) => Text('$v', style: heading(44, color: Colors.white, height: 1)),
            ),
            const SizedBox(height: 8),
            Text('Earned, never sold', style: body(12, color: Palette.dark.accent, weight: FontWeight.w600)),
          ]),
        ),
        const CoinIcon(size: 64),
      ]),
    );
  }
}

class _Checkin extends StatelessWidget {
  const _Checkin({required this.me, required this.busy, required this.onClaim});
  final Me me;
  final bool busy;
  final VoidCallback onClaim;
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final today = me.checkinDay; // the day you are on (or claimed today)
    final rewards = me.checkinRewards;
    return Panel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text('Daily check-in', style: heading(16, color: p.text))),
          Text('Day 7 gives ${rewards.length >= 7 ? rewards[6] : 100}', style: body(12, weight: FontWeight.w600, color: p.accent)),
        ]),
        const SizedBox(height: 14),
        Row(children: [
          for (var d = 1; d <= 7; d++) ...[
            Expanded(child: _Day(day: d, coins: d <= rewards.length ? rewards[d - 1] : 0, done: d < today || (d == today && me.checkinDoneToday), isToday: d == today)),
            if (d < 7) const SizedBox(width: 6),
          ],
        ]),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: me.checkinDoneToday || busy ? null : onClaim,
          child: Text(me.checkinDoneToday
              ? 'Come back tomorrow for day ${today % 7 + 1}'
              : 'Check in, get ${today <= rewards.length ? rewards[today - 1] : 20} coins'),
        ),
        if (me.cfgBool('checkin_reset_on_miss', true)) ...[
          const SizedBox(height: 8),
          Center(child: Text('Missing a day starts the streak again from day 1.', style: body(11, color: p.faint))),
        ],
      ]),
    );
  }
}

class _Day extends StatelessWidget {
  const _Day({required this.day, required this.coins, required this.done, required this.isToday});
  final int day, coins;
  final bool done, isToday;
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final bonus = day == 7;
    return AspectRatio(
      aspectRatio: 0.72,
      child: Container(
        decoration: BoxDecoration(
          color: done ? p.accent.withValues(alpha: 0.16) : (isToday ? p.primary : p.surface2),
          borderRadius: BorderRadius.circular(14),
          border: isToday && !done ? null : Border.all(color: done ? p.accent.withValues(alpha: 0.5) : Colors.transparent),
        ),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Text('Day $day', style: body(9, weight: FontWeight.w600, color: isToday && !done ? Colors.white70 : p.faint)),
          const SizedBox(height: 4),
          done
              ? Icon(Icons.check_circle_rounded, size: 18, color: p.accent)
              : Icon(bonus ? Icons.redeem_rounded : Icons.bolt_rounded, size: 18, color: isToday ? Colors.white : p.accent),
          const SizedBox(height: 2),
          Text('$coins', style: heading(12, color: isToday && !done ? Colors.white : p.text)),
        ]),
      ),
    );
  }
}

class _CapMeter extends StatelessWidget {
  const _CapMeter({required this.me});
  final Me me;
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final resetDate = DateFormat('d MMMM').format(DateTime(DateTime.now().year, DateTime.now().month + 1, 1));
    return Panel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text('Coin unlocks this month', style: heading(15, color: p.text))),
          Text(me.hasPlan ? 'Pass active' : '${me.capUsed} of ${me.capLimit} used',
              style: body(12, weight: FontWeight.w600, color: me.hasPlan ? p.accent : p.muted)),
        ]),
        const SizedBox(height: 12),
        ClipRRect(
          borderRadius: BorderRadius.circular(5),
          child: LinearProgressIndicator(
            value: me.hasPlan ? 1 : (me.capLimit == 0 ? 0 : me.capUsed / me.capLimit),
            minHeight: 8,
            color: me.capLeft == 0 && !me.hasPlan ? p.danger : p.accent,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          me.hasPlan
              ? 'Your pass opens every episode with no limit.'
              : 'Resets on $resetDate. A pass removes the limit.',
          style: body(12, color: p.faint),
        ),
        if (!me.hasPlan) ...[
          const SizedBox(height: 12),
          OutlinedButton(onPressed: () => context.push('/plans'), child: const Text('See passes')),
        ],
      ]),
    );
  }
}

class _RecentHistory extends ConsumerWidget {
  const _RecentHistory();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.pal;
    return ref.watch(coinHistoryProvider).when(
          loading: () => const Padding(padding: EdgeInsets.all(20), child: Loading()),
          error: (_, _) => const SizedBox.shrink(),
          data: (items) => items.isEmpty
              ? Panel(child: Text('No coins yet. Check in above to get your first 20.', style: body(13, color: p.muted)))
              : Panel(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Column(children: [for (final e in items.take(4)) CoinRow(entry: e)]),
                ),
        );
  }
}

class CoinRow extends StatelessWidget {
  const CoinRow({super.key, required this.entry});
  final CoinEntry entry;
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final plus = entry.delta > 0;
    final when = DateFormat('d MMM, h:mm a').format(entry.at);
    return ListTile(
      dense: true,
      leading: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(color: (plus ? p.accent : p.primary).withValues(alpha: 0.14), shape: BoxShape.circle),
        child: Icon(
          switch (entry.reason) {
            'ad_reward' => Icons.smart_display_rounded,
            'checkin' => Icons.event_available_rounded,
            'unlock' => Icons.lock_open_rounded,
            _ => Icons.support_agent_rounded,
          },
          size: 18,
          color: plus ? p.accent : p.primaryHi,
        ),
      ),
      title: Text(coinReason(entry.reason), style: body(14, weight: FontWeight.w600, color: p.text)),
      subtitle: Text(when, style: body(12, color: p.faint)),
      trailing: Text('${plus ? '+' : '−'}${entry.delta.abs()}', style: heading(15, color: plus ? p.accent : p.text)),
    );
  }
}
