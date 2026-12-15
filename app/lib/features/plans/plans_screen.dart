import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/config.dart';
import '../../core/theme.dart';
import '../../data/models.dart';
import '../../data/state.dart';
import '../../services/billing.dart';
import '../../services/prefs.dart';
import '../../services/upi.dart';
import '../../widgets/common.dart';

/// Passes. Play Store build: Google Play subscriptions (RevenueCat).
/// Direct APK build: Weekly/Monthly passes paid once with UPI.
class PlansScreen extends ConsumerStatefulWidget {
  const PlansScreen({super.key});
  @override
  ConsumerState<PlansScreen> createState() => _PlansScreenState();
}

class _PlansScreenState extends ConsumerState<PlansScreen> {
  String _selected = 'monthly';
  bool _busy = false;
  Future<List<Package>>? _packages;
  Future<PassOptions>? _upi;

  @override
  void initState() {
    super.initState();
    ref.read(apiProvider).log('plan_view').ignore();
    if (AppConfig.upiBuild) {
      _upi = ref.read(apiProvider).passOptions();
    } else {
      _packages = Billing.I.packages();
    }
  }

  // ---------- Play Store ----------
  Future<void> _buyPlay(Package pkg) async {
    setState(() => _busy = true);
    ref.read(apiProvider).log('plan_purchase_start', props: {'product': pkg.storeProduct.identifier}).ignore();
    try {
      final ok = await Billing.I.buy(pkg);
      if (!ok || !mounted) return;
      toast(context, 'Payment done. Starting your pass…');
      final me = await ref.read(meProvider.notifier).waitFor((m) => m.hasPlan, timeout: const Duration(seconds: 30));
      if (!mounted) return;
      if (me != null) {
        _success();
      } else {
        toast(context, 'Google Play confirmed your payment. Your pass will appear in a minute.');
      }
    } catch (e) {
      if (mounted) toast(context, "The purchase didn't go through. You haven't been charged.");
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _restore() async {
    setState(() => _busy = true);
    try {
      final ok = await Billing.I.restore();
      await ref.read(meProvider.notifier).waitFor((m) => m.hasPlan, timeout: const Duration(seconds: 10));
      if (mounted) toast(context, ok ? 'Purchase restored.' : 'No earlier purchase found on this Google account.');
    } catch (_) {
      if (mounted) toast(context, "Couldn't restore right now.");
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  // ---------- UPI ----------
  Future<void> _payUpi(PassPlan plan) async {
    setState(() => _busy = true);
    final api = ref.read(apiProvider);
    try {
      ref.read(apiProvider).log('plan_purchase_start', props: {'product': 'upi_${plan.code}'}).ignore();
      final o = await api.createUpiOrder(plan.code);
      final orderId = o['order_id'] as String;
      Prefs.I.pendingUpiOrder = orderId;
      final uri = Upi.buildUri(
        payeeVpa: o['pa'] as String,
        payeeName: o['pn'] as String,
        amount: o['amount'] as num,
        note: o['tn'] as String,
        ref: o['ref'] as String,
      );
      final r = await Upi.pay(uri);
      if (r.result == 'NO_APP') {
        await api.reportUpiResult(orderId, 'NO_APP');
        Prefs.I.pendingUpiOrder = null;
        if (mounted) context.push('/pay/$orderId?noapp=1');
        return;
      }
      // Retry the report a few times so a bad connection does not lose it.
      for (var i = 0; i < 3; i++) {
        try {
          await api.reportUpiResult(orderId, r.result, txnId: r.txnId, raw: r.raw);
          Prefs.I.pendingUpiOrder = null;
          break;
        } catch (_) {
          await Future<void>.delayed(Duration(seconds: 2 * (i + 1)));
        }
      }
      if (mounted) context.push('/pay/$orderId');
    } catch (e) {
      if (mounted) toast(context, '$e'.contains('price not set') ? 'Passes are not on sale yet.' : "Couldn't start the payment. Try again.");
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _success() {
    final p = context.pal;
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.workspace_premium_rounded, size: 56, color: p.accent),
          const SizedBox(height: 12),
          Text('Your pass is on', style: heading(22, color: p.text)),
          const SizedBox(height: 6),
          Text('Every episode is open and there are no ads.', textAlign: TextAlign.center, style: body(14, color: p.muted)),
        ]),
        actions: [
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: () {
                Navigator.pop(ctx);
                context.pop();
              },
              child: const Text('Start watching'),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final me = ref.watch(meProvider).value;
    return Scaffold(
      appBar: AppBar(leading: IconButton(icon: const Icon(Icons.close_rounded), onPressed: () => context.pop())),
      body: ListView(padding: const EdgeInsets.fromLTRB(20, 0, 20, 32), children: [
        Align(
          alignment: Alignment.centerLeft,
          child: Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(gradient: p.primaryGradient, borderRadius: BorderRadius.circular(12)),
            child: const Icon(Icons.workspace_premium_rounded, color: Colors.white, size: 34),
          ),
        ),
        const SizedBox(height: 18),
        Text('Watch everything.\nNo ads.', style: heading(30, color: p.text, height: 1.15)),
        const SizedBox(height: 10),
        Text(
          AppConfig.upiBuild
              ? 'Pay once with any UPI app. No auto-renewal, so nothing to cancel.'
              : 'Billed through Google Play. Cancel any time in Google Play > Subscriptions.',
          style: body(14, color: p.muted, height: 1.5),
        ),
        if (me?.hasPlan == true) ...[
          const SizedBox(height: 16),
          Panel(
            child: Row(children: [
              Icon(Icons.verified_rounded, color: p.accent),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  me!.plan.periodEnd == null ? 'Your pass is active.' : 'Your pass is active until ${_date(me.plan.periodEnd!)}.',
                  style: body(14, weight: FontWeight.w600, color: p.text),
                ),
              ),
            ]),
          ),
        ],
        const SizedBox(height: 22),
        if (AppConfig.upiBuild) _upiBody(p) else _playBody(p, me),
        const SizedBox(height: 22),
        for (final b in const [
          (Icons.lock_open_rounded, 'Every locked episode open'),
          (Icons.block_rounded, 'No ads anywhere'),
          (Icons.all_inclusive_rounded, 'No monthly unlock limit'),
        ])
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(color: p.accent.withValues(alpha: 0.14), shape: BoxShape.circle),
                child: Icon(b.$1, size: 18, color: p.accent),
              ),
              const SizedBox(width: 12),
              Text(b.$2, style: body(14, weight: FontWeight.w500, color: p.text)),
            ]),
          ),
        const SizedBox(height: 12),
        _LegalLine(p: p),
      ]),
    );
  }

  Widget _playBody(Palette p, Me? me) => FutureBuilder<List<Package>>(
        future: _packages,
        builder: (_, snap) {
          if (snap.connectionState != ConnectionState.done) return const Padding(padding: EdgeInsets.all(24), child: Loading());
          final pk = snap.data ?? const <Package>[];
          if (pk.isEmpty) {
            // Store products not set up yet: show the plans with their placeholder prices.
            return Column(children: [
              _PlanCard(
                title: 'Monthly pass',
                subtitle: '30 days of everything',
                price: me?.planDisplayPrice('plan_monthly') ?? 'Price not set',
                badge: 'Best value',
                selected: _selected == 'monthly',
                onTap: () => setState(() => _selected = 'monthly'),
              ),
              const SizedBox(height: 12),
              _PlanCard(
                title: 'Weekly pass',
                subtitle: '7 days of everything',
                price: me?.planDisplayPrice('plan_weekly') ?? 'Price not set',
                selected: _selected == 'weekly',
                onTap: () => setState(() => _selected = 'weekly'),
              ),
              const SizedBox(height: 18),
              const FilledButton(onPressed: null, child: Text('Coming soon')),
            ]);
          }
          final chosen = pk.firstWhere((x) => x.packageType == (_selected == 'weekly' ? PackageType.weekly : PackageType.monthly), orElse: () => pk.first);
          return Column(children: [
            for (final x in pk) ...[
              _PlanCard(
                title: x.packageType == PackageType.weekly ? 'Weekly pass' : 'Monthly pass',
                subtitle: x.packageType == PackageType.weekly ? 'Renews every week' : 'Renews every month',
                price: x.storeProduct.priceString,
                badge: x.packageType == PackageType.monthly ? 'Best value' : null,
                selected: identical(x, chosen),
                onTap: () => setState(() => _selected = x.packageType == PackageType.weekly ? 'weekly' : 'monthly'),
              ),
              const SizedBox(height: 12),
            ],
            const SizedBox(height: 6),
            FilledButton(onPressed: _busy ? null : () => _buyPlay(chosen), child: Text('Continue · ${chosen.storeProduct.priceString}')),
            TextButton(onPressed: _busy ? null : _restore, child: const Text('Restore purchase')),
          ]);
        },
      );

  Widget _upiBody(Palette p) => FutureBuilder<PassOptions>(
        future: _upi,
        builder: (_, snap) {
          if (snap.connectionState != ConnectionState.done) return const Padding(padding: EdgeInsets.all(24), child: Loading());
          final o = snap.data;
          if (o == null || !o.upiEnabled || o.plans.isEmpty) {
            return Panel(child: Text('Passes are not on sale yet. Please check back soon.', style: body(14, color: p.muted)));
          }
          final chosen = o.plans.firstWhere((x) => x.code == _selected, orElse: () => o.plans.first);
          String price(PassPlan x) => x.priceInr == null ? 'Price not set' : '₹${x.priceInr!.toStringAsFixed(x.priceInr! % 1 == 0 ? 0 : 2)}';
          return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            for (final x in o.plans) ...[
              _PlanCard(
                title: x.title,
                subtitle: '${x.days} days of everything',
                price: price(x),
                badge: x.code == 'monthly' ? 'Best value' : null,
                selected: x.code == chosen.code,
                onTap: () => setState(() => _selected = x.code),
              ),
              const SizedBox(height: 12),
            ],
            Text('Buy again any time; the days add up.', style: body(12, color: p.faint), textAlign: TextAlign.center),
            const SizedBox(height: 14),
            if (o.payeeName.isNotEmpty)
              Panel(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Row(children: [
                  Text('Paid to', style: body(13, color: p.muted)),
                  const Spacer(),
                  Text(o.payeeName, style: body(13, weight: FontWeight.w600, color: p.text)),
                ]),
              ),
            const SizedBox(height: 14),
            FilledButton(
              onPressed: _busy || chosen.priceInr == null ? null : () => _payUpi(chosen),
              child: _busy
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : Text('Pay ${price(chosen)} with UPI'),
            ),
            const SizedBox(height: 10),
            Text('Google Pay, PhonePe, Paytm, BHIM, CRED. Your pass starts once the payment is confirmed.',
                textAlign: TextAlign.center, style: body(12, color: p.faint, height: 1.45)),
          ]);
        },
      );
}

String _date(DateTime d) {
  const m = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  final l = d.toLocal();
  return '${l.day} ${m[l.month - 1]} ${l.year}';
}

class _PlanCard extends StatelessWidget {
  const _PlanCard({required this.title, required this.subtitle, required this.price, this.badge, required this.selected, required this.onTap});
  final String title, subtitle, price;
  final String? badge;
  final bool selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Semantics(
      selected: selected,
      button: true,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: selected ? p.primary.withValues(alpha: p.isDark ? 0.18 : 0.08) : p.surface1,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: selected ? p.primary : p.line, width: selected ? 2 : 1),
          ),
          child: Row(children: [
            Icon(selected ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded, color: selected ? p.primary : p.faint),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Wrap(spacing: 8, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
                  Text(title, style: heading(16, color: p.text)),
                  if (badge != null) Pill(text: badge!, color: p.accent, textColor: p.onAccent),
                ]),
                const SizedBox(height: 3),
                Text(subtitle, style: body(12, color: p.muted)),
              ]),
            ),
            const SizedBox(width: 10),
            Text(price, style: heading(17, color: p.text)),
          ]),
        ),
      ),
    );
  }
}

/// Small print under the passes: what you agree to and where the rules are.
class _LegalLine extends StatelessWidget {
  const _LegalLine({required this.p});
  final Palette p;
  @override
  Widget build(BuildContext context) {
    final small = body(12, color: p.faint, height: 1.5);
    Widget link(String text, String url) => InkWell(
          onTap: () => launchUrl(Uri.parse(url)),
          child: Text(text, style: small.copyWith(color: p.accent, decoration: TextDecoration.underline, decorationColor: p.accent)),
        );
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(
        AppConfig.upiBuild
            ? 'UPI passes are one-time payments and never renew. Your pass starts once we confirm the payment, usually within a few hours.'
            : 'Passes renew automatically until you cancel in Google Play > Payments & subscriptions. You keep access until the end of the period you paid for.',
        style: small,
      ),
      const SizedBox(height: 8),
      Wrap(spacing: 14, runSpacing: 6, children: [
        link('Terms of use', AppConfig.termsUrl),
        link('Refunds', AppConfig.refundsUrl),
        link('Coins and passes rules', AppConfig.coinsRulesUrl),
        link('Privacy', AppConfig.privacyUrl),
      ]),
    ]);
  }
}
