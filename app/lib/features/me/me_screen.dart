import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/config.dart';
import '../../core/theme.dart';
import '../../data/models.dart';
import '../../data/settings.dart';
import '../../data/state.dart';
import '../../services/prefs.dart';
import '../../widgets/common.dart';

/// Profile: account, pass, notifications, appearance, safety, help and legal.
class MeScreen extends ConsumerStatefulWidget {
  const MeScreen({super.key});
  @override
  ConsumerState<MeScreen> createState() => _MeScreenState();
}

class _MeScreenState extends ConsumerState<MeScreen> with WidgetsBindingObserver {
  bool? _notifOn;
  String _version = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _checkNotif();
    PackageInfo.fromPlatform().then((i) => mounted ? setState(() => _version = '${i.version} (${i.buildNumber})') : null);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // Coming back from the phone's settings: check again.
  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.resumed) _checkNotif();
  }

  Future<void> _checkNotif() async {
    final st = await Permission.notification.status;
    if (mounted) setState(() => _notifOn = st.isGranted);
  }

  Future<void> _deleteAccount() async {
    final p = context.pal;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete your account?'),
        content: const Text(
            'Your coins, unlocked episodes, history and saved shows will be permanently deleted within 7 days. An active Google Play subscription must be cancelled separately in Google Play.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text('Keep account', style: body(14, color: p.muted))),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text('Delete', style: body(14, weight: FontWeight.w700, color: p.danger))),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await ref.read(apiProvider).requestDeletion();
      if (mounted) toast(context, "Request received. We'll delete your account within 7 days.");
    } catch (_) {
      if (mounted) toast(context, "Couldn't send the request. Try again.");
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final me = ref.watch(meProvider).value;
    final mode = ref.watch(themeModeProvider);
    return Scaffold(
      appBar: AppBar(title: Text('Profile', style: heading(26, color: p.text)), toolbarHeight: 64),
      body: me == null
          ? const Loading()
          : ListView(padding: const EdgeInsets.fromLTRB(20, 4, 20, 40), children: [
              _AccountCard(me: me),
              const SizedBox(height: 14),
              _PassCard(me: me),
              if (_notifOn == false) ...[
                const SizedBox(height: 14),
                Panel(
                  child: Row(children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(color: p.accent.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(14)),
                      child: Icon(Icons.notifications_active_rounded, color: p.accent),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('Turn on notifications', style: heading(14, color: p.text)),
                        const SizedBox(height: 2),
                        Text('New episodes and check-in reminders. Opens your phone settings.', style: body(12, color: p.muted, height: 1.35)),
                      ]),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      onPressed: openAppSettings,
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(0, 40),
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        textStyle: heading(13),
                      ),
                      child: const Text('Turn on', maxLines: 1, softWrap: false),
                    ),
                  ]),
                ),
              ],
              _Group(title: 'Watching', children: [
                _Tile(
                  icon: Icons.palette_outlined,
                  title: 'Appearance',
                  subtitle: switch (mode) { ThemeMode.light => 'Light', ThemeMode.dark => 'Dark', _ => 'Device default' },
                  onTap: () => context.push('/settings/theme'),
                ),
                _Switch(
                  icon: Icons.family_restroom_rounded,
                  title: 'Family-safe mode',
                  subtitle: 'Hide shows rated 16+ and A',
                  value: me.familySafe,
                  onChanged: (v) async {
                    await ref.read(apiProvider).setFamilySafe(v);
                    await ref.read(meProvider.notifier).refresh();
                    ref.invalidate(homeProvider);
                  },
                ),
                _Switch(
                  icon: Icons.lock_open_rounded,
                  title: 'Auto-unlock next episode',
                  subtitle: 'Use coins without asking when you have enough',
                  value: Prefs.I.autoUnlock,
                  onChanged: (v) => setState(() => Prefs.I.autoUnlock = v),
                ),
                _Tile(icon: Icons.receipt_long_rounded, title: 'Coin history', onTap: () => context.push('/coins')),
              ]),
              _Group(title: 'Help', children: [
                _Tile(icon: Icons.support_agent_rounded, title: 'Help and support', subtitle: 'We reply within 24 hours', onTap: () => context.push('/help')),
                _Tile(icon: Icons.gavel_rounded, title: 'Grievance officer', onTap: () => context.push('/grievance')),
              ]),
              _Group(title: 'Policies', children: [
                _Tile(icon: Icons.privacy_tip_outlined, title: 'Privacy policy', onTap: () => launchUrl(Uri.parse(AppConfig.privacyUrl))),
                _Tile(icon: Icons.description_outlined, title: 'Terms of use', onTap: () => launchUrl(Uri.parse(AppConfig.termsUrl))),
                _Tile(icon: Icons.currency_rupee_rounded, title: 'Refunds and cancellation', onTap: () => launchUrl(Uri.parse(AppConfig.refundsUrl))),
                _Tile(icon: Icons.toll_rounded, title: 'Coins, rewards and passes', onTap: () => launchUrl(Uri.parse(AppConfig.coinsRulesUrl))),
                _Tile(icon: Icons.shield_outlined, title: 'Content ratings', subtitle: 'What U, U/A and A mean', onTap: () => launchUrl(Uri.parse(AppConfig.ratingsUrl))),
              ]),
              _Group(title: 'Account', children: [
                _Tile(icon: Icons.delete_outline_rounded, title: 'Delete my account', danger: true, onTap: _deleteAccount),
              ]),
              const SizedBox(height: 24),
              Center(child: Wordmark(size: 16, color: p.faint)),
              const SizedBox(height: 4),
              Center(child: Text('Version $_version', style: body(11, color: p.faint))),
            ]),
    );
  }
}

class _AccountCard extends StatelessWidget {
  const _AccountCard({required this.me});
  final Me me;
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final shortId = me.userId.length > 8 ? me.userId.substring(0, 8) : me.userId;
    return Panel(
      gradient: p.heroGradient,
      padding: const EdgeInsets.all(18),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          CircleAvatar(
            radius: 26,
            backgroundColor: Colors.white.withValues(alpha: 0.15),
            child: const Icon(Icons.person_rounded, color: Colors.white, size: 28),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(me.isGuest ? 'Guest' : (me.authType == 'phone' ? 'Phone account' : 'Google account'),
                  style: heading(18, color: Colors.white)),
              const SizedBox(height: 2),
              GestureDetector(
                onTap: () {
                  Clipboard.setData(ClipboardData(text: me.userId));
                  toast(context, 'Your ID is copied');
                },
                child: Row(children: [
                  Text('ID $shortId · tap to copy', style: body(12, color: Colors.white70)),
                  const SizedBox(width: 4),
                  const Icon(Icons.copy_rounded, size: 12, color: Colors.white70),
                ]),
              ),
            ]),
          ),
          const CoinPill(onVideo: true),
        ]),
        if (me.isGuest && AppConfig.accountLinkingEnabled) ...[
          const SizedBox(height: 16),
          Material(
            color: Colors.white,
            shape: const StadiumBorder(),
            child: InkWell(
              customBorder: const StadiumBorder(),
              onTap: () => toast(context, 'Sign-in is coming soon.'),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  const Icon(Icons.cloud_done_rounded, size: 18, color: Color(0xFF14101F)),
                  const SizedBox(width: 8),
                  Text('Save my progress', style: body(14, weight: FontWeight.w600, color: const Color(0xFF14101F))),
                ]),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text('Sign in with phone or Google to keep your coins on a new phone.', style: body(12, color: Colors.white70)),
        ],
      ]),
    );
  }
}

class _PassCard extends StatelessWidget {
  const _PassCard({required this.me});
  final Me me;
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final end = me.plan.periodEnd?.toLocal();
    final until = end == null ? '' : ' until ${end.day}/${end.month}/${end.year}';
    return Panel(
      onTap: () => context.push('/plans'),
      child: Row(children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(gradient: p.primaryGradient, borderRadius: BorderRadius.circular(14)),
          child: const Icon(Icons.workspace_premium_rounded, color: Colors.white),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Your pass', style: body(12, color: p.muted)),
            const SizedBox(height: 2),
            Text(me.hasPlan ? 'Active$until' : 'No active pass', style: heading(15, color: p.text)),
          ]),
        ),
        Text(me.hasPlan ? 'Manage' : 'Get a pass', style: body(13, weight: FontWeight.w700, color: p.isDark ? p.accent : p.primary)),
        Icon(Icons.chevron_right_rounded, color: p.faint),
      ]),
    );
  }
}

class _Group extends StatelessWidget {
  const _Group({required this.title, required this.children});
  final String title;
  final List<Widget> children;
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(4, 24, 4, 8),
        child: Text(title.toUpperCase(), style: body(11, weight: FontWeight.w700, color: p.faint).copyWith(letterSpacing: 1)),
      ),
      Panel(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Column(children: [
          for (var i = 0; i < children.length; i++) ...[
            children[i],
            if (i < children.length - 1) Divider(indent: 56, color: p.line.withValues(alpha: 0.6)),
          ],
        ]),
      ),
    ]);
  }
}

class _Tile extends StatelessWidget {
  const _Tile({required this.icon, required this.title, this.subtitle, this.onTap, this.danger = false});
  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback? onTap;
  final bool danger;
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return ListTile(
      onTap: onTap,
      leading: Icon(icon, color: danger ? p.danger : p.muted),
      title: Text(title, style: body(14, weight: FontWeight.w600, color: danger ? p.danger : p.text)),
      subtitle: subtitle == null ? null : Text(subtitle!, style: body(12, color: p.faint)),
      trailing: Icon(Icons.chevron_right_rounded, color: p.faint),
    );
  }
}

class _Switch extends StatelessWidget {
  const _Switch({required this.icon, required this.title, required this.subtitle, required this.value, required this.onChanged});
  final IconData icon;
  final String title, subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return SwitchListTile(
      value: value,
      onChanged: onChanged,
      secondary: Icon(icon, color: p.muted),
      title: Text(title, style: body(14, weight: FontWeight.w600, color: p.text)),
      subtitle: Text(subtitle, style: body(12, color: p.faint)),
    );
  }
}
