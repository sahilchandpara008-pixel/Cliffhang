import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme.dart';
import '../../data/models.dart';
import '../../data/state.dart';
import '../../services/meta_events.dart';
import '../../widgets/common.dart';

/// After a UPI payment: shows only what the SERVER says about the order.
class PayStatusScreen extends ConsumerStatefulWidget {
  const PayStatusScreen({super.key, required this.orderId, this.noApp = false});
  final String orderId;
  final bool noApp;
  @override
  ConsumerState<PayStatusScreen> createState() => _PayStatusScreenState();
}

class _PayStatusScreenState extends ConsumerState<PayStatusScreen> {
  UpiOrder? _o;
  Timer? _poll;
  final _utr = TextEditingController();
  bool _sending = false;
  String? _utrMsg;

  @override
  void initState() {
    super.initState();
    _load();
    _poll = Timer.periodic(const Duration(seconds: 10), (_) {
      if (_o?.status == 'submitted' || _o?.status == 'created') _load();
    });
  }

  Future<void> _load() async {
    final o = await ref.read(apiProvider).order(widget.orderId);
    if (!mounted) return;
    final wasPaid = _o?.status == 'paid';
    final watching = _o != null; // only count a purchase we saw change to paid
    setState(() => _o = o);
    if (o?.status == 'paid' && !wasPaid) {
      ref.read(meProvider.notifier).refresh();
      if (o != null && watching) MetaEvents.passBought(o.planCode, o.amount.toDouble()).ignore();
    }
  }

  Future<void> _sendUtr() async {
    setState(() {
      _sending = true;
      _utrMsg = null;
    });
    try {
      await ref.read(apiProvider).submitUtr(widget.orderId, _utr.text);
      setState(() => _utrMsg = 'Thanks. We will match it with your payment.');
      _load();
    } catch (e) {
      setState(() => _utrMsg = 'The UTR is the 12-digit number in your UPI app.');
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  void dispose() {
    _poll?.cancel();
    _utr.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final o = _o;
    return Scaffold(
      appBar: AppBar(leading: IconButton(icon: const Icon(Icons.close_rounded), onPressed: () => context.go('/feed'))),
      body: o == null
          ? const Loading()
          : ListView(padding: const EdgeInsets.fromLTRB(24, 8, 24, 32), children: [
              ..._header(p, o),
              const SizedBox(height: 24),
              Panel(
                child: Column(children: [
                  _row(p, 'Pass', o.planCode == 'weekly' ? 'Weekly pass · ${o.days} days' : 'Monthly pass · ${o.days} days'),
                  _row(p, 'Amount', '₹${o.amount}'),
                  _row(p, 'Order reference', o.ref, copy: true),
                ]),
              ),
              const SizedBox(height: 8),
              Text('Quote the order reference if you contact support.', style: body(12, color: p.faint)),
              if (o.status == 'submitted' || o.status == 'created') ...[
                const SizedBox(height: 24),
                Text('Already paid? Enter the 12-digit UTR from your UPI app', style: heading(14, color: p.text)),
                const SizedBox(height: 10),
                Row(children: [
                  Expanded(
                    child: TextField(
                      controller: _utr,
                      keyboardType: TextInputType.number,
                      maxLength: 12,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: const InputDecoration(hintText: 'UTR number', counterText: ''),
                    ),
                  ),
                  const SizedBox(width: 10),
                  SizedBox(
                    width: 96,
                    child: FilledButton(onPressed: _sending ? null : _sendUtr, style: FilledButton.styleFrom(minimumSize: const Size(96, 52)), child: const Text('Send')),
                  ),
                ]),
                const SizedBox(height: 8),
                Text(_utrMsg ?? 'This speeds up the check. It does not start the pass by itself.', style: body(12, color: _utrMsg == null ? p.faint : p.accent)),
              ],
              const SizedBox(height: 28),
              ..._actions(p, o),
            ]),
    );
  }

  List<Widget> _header(Palette p, UpiOrder o) {
    final (icon, color, title, text) = switch (o.status) {
      'paid' => (Icons.check_circle_rounded, p.success, 'Payment received', 'Your pass is on. Every episode is open and there are no ads.'),
      'submitted' => (
          Icons.hourglass_top_rounded,
          p.accent,
          "We're checking your payment",
          'This usually takes a few minutes. If money left your account, your pass will be activated. You can keep watching meanwhile.'
        ),
      'failed' => (Icons.error_rounded, p.danger, 'Payment failed', 'No money was taken. You can try again.'),
      'revoked' => (Icons.block_rounded, p.danger, 'Payment not confirmed', "We couldn't confirm this payment. Contact support with the order reference."),
      _ when widget.noApp => (Icons.apps_outage_rounded, p.danger, 'No UPI app found', 'Install Google Pay, PhonePe, Paytm or BHIM to pay.'),
      _ => (Icons.undo_rounded, p.muted, "You didn't finish the payment", 'No money was taken. Your order is saved, so you can try again.'),
    };
    return [
      const SizedBox(height: 12),
      Container(
        width: 72,
        height: 72,
        decoration: BoxDecoration(color: color.withValues(alpha: 0.15), shape: BoxShape.circle),
        child: Icon(icon, color: color, size: 36),
      ),
      const SizedBox(height: 18),
      Text(title, style: heading(24, color: p.text)),
      const SizedBox(height: 8),
      Text(text, style: body(14, color: p.muted, height: 1.5)),
    ];
  }

  List<Widget> _actions(Palette p, UpiOrder o) => switch (o.status) {
        'paid' => [FilledButton(onPressed: () => context.go('/feed'), child: const Text('Start watching'))],
        'submitted' => [OutlinedButton(onPressed: () => context.go('/feed'), child: const Text('Keep watching'))],
        'revoked' => [OutlinedButton(onPressed: () => context.push('/help'), child: const Text('Contact support'))],
        _ => [
            FilledButton(onPressed: () => context.pushReplacement('/plans'), child: const Text('Try again')),
            const SizedBox(height: 10),
            OutlinedButton(onPressed: () => context.go('/feed'), child: const Text('Not now')),
          ],
      };

  Widget _row(Palette p, String k, String v, {bool copy = false}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 7),
        child: Row(children: [
          Text(k, style: body(13, color: p.muted)),
          const Spacer(),
          Flexible(child: Text(v, textAlign: TextAlign.right, style: body(13, weight: FontWeight.w600, color: p.text))),
          if (copy)
            IconButton(
              visualDensity: VisualDensity.compact,
              icon: Icon(Icons.copy_rounded, size: 16, color: p.faint),
              onPressed: () {
                Clipboard.setData(ClipboardData(text: v));
                toast(context, 'Copied');
              },
            ),
        ]),
      );
}
