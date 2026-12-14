import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme.dart';
import '../../data/state.dart';
import '../../services/ads.dart';
import '../../services/billing.dart';
import '../../services/firebase_setup.dart';
import '../../services/meta_events.dart';
import '../../services/prefs.dart';
import '../../widgets/common.dart';

/// Silent guest sign-in, then straight into the feed. No sign-up screen.
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});
  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _anim =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..forward();
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    setState(() => _failed = false);
    try {
      final api = ref.read(apiProvider);
      final firstOpen = !Prefs.I.registered;
      final me = await api.signInSilently(Prefs.I.deviceId);
      if (firstOpen) {
        Prefs.I.registered = true;
        MetaEvents.registered().ignore();
      }
      ref.read(meProvider.notifier).set(me);
      // None of these block the app while their keys are not set yet.
      Ads.I.init(me.userId);
      Billing.I.init(me.userId);
      FirebaseSetup.afterLogin(api, me.userId);
      await Future<void>.delayed(const Duration(milliseconds: 350));
      if (mounted) context.go('/feed');
    } catch (e) {
      if (mounted) setState(() => _failed = true);
    }
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const p = Palette.dark;
    return Theme(
      data: darkTheme,
      child: Scaffold(
        backgroundColor: p.bg,
        body: Stack(children: [
          Positioned(left: -160, top: 80, child: _orb(460, const Color(0xFF231A52))),
          Positioned(right: -120, bottom: 140, child: _orb(300, const Color(0xFF3A2A80))),
          Center(
            child: FadeTransition(
              opacity: CurvedAnimation(parent: _anim, curve: Curves.easeOut),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                const Wordmark(size: 40),
                const SizedBox(height: 10),
                Text('Real stories, fair price', style: body(15, color: p.muted)),
                const SizedBox(height: 48),
                if (_failed) ...[
                  Text("We couldn't connect", style: heading(16, color: p.text)),
                  const SizedBox(height: 6),
                  Text('Check your internet and try again.', style: body(13, color: p.muted)),
                  const SizedBox(height: 18),
                  SizedBox(width: 200, child: FilledButton(onPressed: _start, child: const Text('Try again'))),
                ] else
                  SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2, color: p.accent)),
              ]),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _orb(double size, Color c) => Container(width: size, height: size, decoration: BoxDecoration(color: c, shape: BoxShape.circle));
}
