import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

/// Small local settings. Nothing here affects coins: those live on the server.
class Prefs {
  Prefs._(this._p);
  final SharedPreferences _p;
  static late Prefs I;

  static Future<void> init() async => I = Prefs._(await SharedPreferences.getInstance());

  String get deviceId {
    var id = _p.getString('device_id');
    if (id == null) {
      id = const Uuid().v4();
      _p.setString('device_id', id);
    }
    return id;
  }

  /// 0 = device default, 1 = light, 2 = dark
  int get themeMode => _p.getInt('theme_mode') ?? 0;
  set themeMode(int v) => _p.setInt('theme_mode', v);

  bool get askedNotifications => _p.getBool('asked_notifications') ?? false;
  set askedNotifications(bool v) => _p.setBool('asked_notifications', v);

  /// UPI order that was sent to a UPI app but whose result we have not reported yet.
  String? get pendingUpiOrder => _p.getString('pending_upi_order');
  set pendingUpiOrder(String? v) => v == null ? _p.remove('pending_upi_order') : _p.setString('pending_upi_order', v);

  /// Set after the first successful sign-in on this install (used for the install event).
  bool get registered => _p.getBool('registered') ?? false;
  set registered(bool v) => _p.setBool('registered', v);

  bool get seenSwipeHint => _p.getBool('seen_swipe_hint') ?? false;
  set seenSwipeHint(bool v) => _p.setBool('seen_swipe_hint', v);

  /// When on, reaching a locked episode spends coins without asking (the viewer turns this on).
  bool get autoUnlock => _p.getBool('auto_unlock') ?? false;
  set autoUnlock(bool v) => _p.setBool('auto_unlock', v);

  DateTime? get lastRewardedAt {
    final ms = _p.getInt('last_rewarded_at');
    return ms == null ? null : DateTime.fromMillisecondsSinceEpoch(ms);
  }

  set lastRewardedAt(DateTime? v) =>
      v == null ? _p.remove('last_rewarded_at') : _p.setInt('last_rewarded_at', v.millisecondsSinceEpoch);
}
