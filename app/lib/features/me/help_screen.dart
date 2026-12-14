import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/theme.dart';
import '../../data/models.dart';
import '../../data/state.dart';
import '../../widgets/common.dart';

class HelpScreen extends ConsumerStatefulWidget {
  const HelpScreen({super.key});
  @override
  ConsumerState<HelpScreen> createState() => _HelpScreenState();
}

class _HelpScreenState extends ConsumerState<HelpScreen> {
  final _msg = TextEditingController();
  final _contact = TextEditingController();
  bool _sending = false;

  static const _faq = [
    ('How do I get coins?', 'Check in every day on the Rewards tab, or watch an ad for 20 coins. Coins are never sold.'),
    ('Why can’t I unlock more episodes?', 'Coins can unlock up to 10 episodes a month. The limit resets on the 1st, and a pass removes it.'),
    ('I watched an ad but got no coins', 'Coins arrive within a minute after the ad finishes. Pull down on Rewards to refresh. If they still do not arrive, write to us below.'),
    ('How do I cancel my pass?', 'Google Play passes: Google Play > Profile > Payments and subscriptions. UPI passes do not renew, so there is nothing to cancel.'),
  ];

  Future<void> _send() async {
    if (_msg.text.trim().length < 5) {
      toast(context, 'Tell us a little more so we can help.');
      return;
    }
    setState(() => _sending = true);
    try {
      await ref.read(apiProvider).createTicket(_msg.text, _contact.text.trim().isEmpty ? null : _contact.text.trim());
      _msg.clear();
      ref.invalidate(ticketsProvider);
      if (mounted) toast(context, "Sent. We'll reply here within 24 hours.");
    } catch (_) {
      if (mounted) toast(context, "Couldn't send. Try again.");
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  void dispose() {
    _msg.dispose();
    _contact.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final me = ref.watch(meProvider).value;
    return Scaffold(
      appBar: AppBar(title: const Text('Help and support')),
      body: ListView(padding: const EdgeInsets.fromLTRB(20, 4, 20, 40), children: [
        Text('Common questions', style: heading(16, color: p.text)),
        const SizedBox(height: 10),
        Panel(
          padding: EdgeInsets.zero,
          child: Column(children: [
            for (final f in _faq)
              Theme(
                data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                child: ExpansionTile(
                  title: Text(f.$1, style: body(14, weight: FontWeight.w600, color: p.text)),
                  iconColor: p.accent,
                  collapsedIconColor: p.faint,
                  childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  children: [Text(f.$2, style: body(13, color: p.muted, height: 1.5))],
                ),
              ),
          ]),
        ),
        const SizedBox(height: 24),
        Text('Write to us', style: heading(16, color: p.text)),
        const SizedBox(height: 10),
        TextField(controller: _msg, maxLines: 5, maxLength: 1000, decoration: const InputDecoration(hintText: 'What happened? Include the show and episode if it is about a video.')),
        const SizedBox(height: 4),
        TextField(controller: _contact, decoration: const InputDecoration(hintText: 'Phone or email (optional)')),
        const SizedBox(height: 14),
        FilledButton(onPressed: _sending ? null : _send, child: const Text('Send message')),
        if (me != null && me.supportEmail.isNotEmpty) ...[
          const SizedBox(height: 8),
          TextButton(onPressed: () => launchUrl(Uri(scheme: 'mailto', path: me.supportEmail)), child: Text('Or email ${me.supportEmail}')),
        ],
        const SizedBox(height: 16),
        ref.watch(ticketsProvider).maybeWhen(
              data: (t) => t.isEmpty
                  ? const SizedBox.shrink()
                  : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('Your messages', style: heading(16, color: p.text)),
                      const SizedBox(height: 10),
                      for (final x in t) _TicketCard(t: x),
                    ]),
              orElse: () => const SizedBox.shrink(),
            ),
      ]),
    );
  }
}

class _TicketCard extends StatelessWidget {
  const _TicketCard({required this.t});
  final Ticket t;
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final (label, color) = switch (t.status) {
      'answered' => ('Answered', p.accent),
      'closed' => ('Closed', p.faint),
      _ => ('Open', p.primaryHi),
    };
    return Panel(
      margin: const EdgeInsets.only(bottom: 10),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Pill(text: label, color: color.withValues(alpha: 0.15), textColor: color),
          const Spacer(),
          Text(DateFormat('d MMM, h:mm a').format(t.createdAt), style: body(11, color: p.faint)),
        ]),
        const SizedBox(height: 10),
        Text(t.message, style: body(13, color: p.text, height: 1.45)),
        if (t.reply != null && t.reply!.isNotEmpty) ...[
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: p.surface2, borderRadius: BorderRadius.circular(14)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Cliffhang support', style: body(11, weight: FontWeight.w700, color: p.accent)),
              const SizedBox(height: 4),
              Text(t.reply!, style: body(13, color: p.text, height: 1.45)),
            ]),
          ),
        ],
      ]),
    );
  }
}
