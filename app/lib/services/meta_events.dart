import 'package:facebook_app_events/facebook_app_events.dart';
import 'package:flutter/foundation.dart';

import '../core/config.dart';

/// Meta (Facebook) app events, used to measure Cliffhang's own ads on Facebook and
/// Instagram (installs, first open, episodes watched, passes bought). Does nothing
/// until META_ENABLED=true and meta.appId is set (see docs/04-KEYS-CHECKLIST.md).
class MetaEvents {
  static final _fb = FacebookAppEvents();

  static bool get _on => AppConfig.metaEnabled;

  static Future<void> _safe(Future<void> Function() f) async {
    if (!_on) return;
    try {
      await f();
    } catch (e) {
      debugPrint('Meta events: $e');
    }
  }

  /// First time this installation gets an account.
  static Future<void> registered() => _safe(() => _fb.logCompletedRegistration(registrationMethod: 'guest'));

  /// An episode started playing.
  static Future<void> watched(String showId, int episode) =>
      _safe(() => _fb.logViewContent(id: showId, type: 'episode', content: {'episode': episode}));

  /// A pass became active after a payment (UPI). Play purchases are logged by the SDK itself.
  static Future<void> passBought(String plan, double amountInr) =>
      _safe(() => _fb.logPurchase(amount: amountInr, currency: 'INR', parameters: {'fb_content_id': plan}));
}
