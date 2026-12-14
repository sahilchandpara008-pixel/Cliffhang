import 'package:supabase_flutter/supabase_flutter.dart';

import 'models.dart';

/// Thin wrapper over the Supabase server functions. The app never writes coins,
/// unlocks or plans itself: it only calls these functions.
class Api {
  Api(this._db);
  final SupabaseClient _db;

  static Api get instance => Api(Supabase.instance.client);

  String? get userId => _db.auth.currentUser?.id;

  Future<Map<String, dynamic>> _obj(String fn, [Map<String, dynamic>? params]) async {
    final r = await _db.rpc(fn, params: params);
    return Map<String, dynamic>.from(r as Map);
  }

  Future<List<Map<String, dynamic>>> _list(String fn, [Map<String, dynamic>? params]) async {
    final r = await _db.rpc(fn, params: params);
    return (r as List? ?? const []).map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  /// Silent guest login. Reuses the saved session when there is one.
  Future<Me> signInSilently(String deviceId) async {
    if (_db.auth.currentSession == null) {
      await _db.auth.signInAnonymously(data: {'device_id': deviceId});
    }
    return Me.fromJson(await _obj('ensure_guest_user', {'p_device_id': deviceId}));
  }

  Future<Me> me() async => Me.fromJson(await _obj('get_me'));

  Future<List<Show>> feed({int limit = 8, int offset = 0}) async =>
      (await _list('get_feed', {'p_limit': limit, 'p_offset': offset})).map(Show.fromJson).toList();

  Future<List<HomeRow>> home() async => (await _list('get_home')).map(HomeRow.fromJson).toList();

  Future<Show?> show(String id) async {
    final r = await _db.rpc('get_show', params: {'p_show_id': id});
    return r == null ? null : Show.fromJson(Map<String, dynamic>.from(r as Map));
  }

  Future<List<Show>> search(String q) async => (await _list('search_shows', {'p_q': q})).map(Show.fromJson).toList();
  Future<List<Show>> myList() async => (await _list('my_list')).map(Show.fromJson).toList();

  Future<List<Show>> history() async {
    final rows = await home();
    return rows.where((r) => r.kind == 'continue').expand((r) => r.items).toList();
  }

  /// charge=false never spends coins (used to check access and to preload).
  Future<EpisodeGate> startEpisode(String episodeId, {required bool charge}) async =>
      EpisodeGate.fromJson(await _obj('start_episode', {'p_episode_id': episodeId, 'p_charge': charge}));

  /// Signed video link. Throws [LockedException] when the server says the episode is locked.
  Future<Playback> playback(String episodeId) async {
    try {
      final res = await _db.functions.invoke('video-playback', body: {'episode_id': episodeId});
      final data = Map<String, dynamic>.from(res.data as Map);
      return Playback(data['hls_url'] as String, data['thumbnail_url'] as String?, DateTime.now(),
          (data['expires_in'] as num?)?.toInt() ?? 21600);
    } on FunctionException catch (e) {
      final d = e.details is Map ? Map<String, dynamic>.from(e.details as Map) : <String, dynamic>{};
      if (e.status == 403) throw LockedException(d['reason'] as String?);
      if (e.status == 409) throw const NotReadyException();
      rethrow;
    }
  }

  Future<Map<String, dynamic>> claimCheckin() => _obj('claim_checkin');
  Future<Map<String, dynamic>> toggleLike(String episodeId) => _obj('toggle_like', {'p_episode_id': episodeId});
  Future<bool> toggleBookmark(String showId) async =>
      (await _obj('toggle_bookmark', {'p_show_id': showId}))['bookmarked'] == true;

  Future<void> saveProgress(String episodeId, int positionSec, {bool completed = false}) =>
      _db.rpc('save_progress', params: {'p_episode_id': episodeId, 'p_position_sec': positionSec, 'p_completed': completed});

  Future<void> log(String name, {String? showId, String? episodeId, Map<String, dynamic>? props}) async {
    try {
      await _db.rpc('log_event', params: {'p_name': name, 'p_show_id': showId, 'p_episode_id': episodeId, 'p_props': props});
    } catch (_) {/* analytics must never break the app */}
  }

  Future<void> setFamilySafe(bool on) => _db.rpc('set_family_safe', params: {'p_on': on});
  Future<void> registerPushToken(String token) => _db.rpc('register_push_token', params: {'p_token': token});

  Future<List<CoinEntry>> coinHistory() async => (await _list('my_coin_history', {'p_limit': 100})).map(CoinEntry.fromJson).toList();

  Future<int> createTicket(String message, String? contact) async =>
      (await _db.rpc('create_support_ticket', params: {'p_message': message, 'p_contact': contact})) as int;

  Future<List<Ticket>> myTickets() async {
    final rows = await _db.from('support_tickets').select().order('created_at', ascending: false).limit(50);
    return rows.map(Ticket.fromJson).toList();
  }

  Future<void> requestDeletion() => _db.rpc('request_account_deletion');

  // ---------- UPI passes (direct-APK build only) ----------
  Future<PassOptions> passOptions() async => PassOptions.fromJson(await _obj('get_pass_options'));
  Future<Map<String, dynamic>> createUpiOrder(String plan) => _obj('create_upi_order', {'p_plan': plan});
  Future<Map<String, dynamic>> reportUpiResult(String orderId, String result, {String? txnId, String? raw}) =>
      _obj('report_upi_result', {'p_order_id': orderId, 'p_result': result, 'p_txn_id': txnId, 'p_raw': raw});
  Future<Map<String, dynamic>> submitUtr(String orderId, String utr) => _obj('submit_utr', {'p_order_id': orderId, 'p_utr': utr});

  Future<UpiOrder?> order(String orderId) async {
    final r = await _db.from('payment_orders').select().eq('id', orderId).maybeSingle();
    return r == null ? null : UpiOrder.fromJson(r);
  }
}

class LockedException implements Exception {
  const LockedException(this.reason);
  final String? reason;
}

class NotReadyException implements Exception {
  const NotReadyException();
}
