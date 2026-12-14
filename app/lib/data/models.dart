// Plain data classes built from the JSON the server functions return.

int _i(dynamic v, [int d = 0]) => v is int ? v : (v is num ? v.toInt() : int.tryParse('$v') ?? d);
bool _b(dynamic v) => v == true;
List<String> _sl(dynamic v) => v is List ? v.map((e) => '$e').toList() : const [];

enum Access { free, plan, unlocked, locked }

Access accessFrom(String? s) => switch (s) {
      'plan' => Access.plan,
      'unlocked' => Access.unlocked,
      'locked' => Access.locked,
      _ => Access.free,
    };

class Episode {
  Episode({
    required this.id,
    required this.showId,
    required this.number,
    this.title,
    this.durationSec,
    this.thumbnailUrl,
    required this.isLocked,
    required this.price,
    required this.access,
    required this.liked,
    required this.likeCount,
  });

  final String id;
  final String showId;
  final int number;
  final String? title;
  final int? durationSec;
  final String? thumbnailUrl;
  final bool isLocked;
  final int price;
  Access access;
  bool liked;
  int likeCount;

  bool get canPlay => access != Access.locked;

  factory Episode.fromJson(Map<String, dynamic> j) => Episode(
        id: j['id'] as String,
        showId: j['show_id'] as String,
        number: _i(j['number'], 1),
        title: j['title'] as String?,
        durationSec: j['duration_sec'] == null ? null : _i(j['duration_sec']),
        thumbnailUrl: j['thumbnail_url'] as String?,
        isLocked: _b(j['is_locked']),
        price: _i(j['price'], 20),
        access: accessFrom(j['access'] as String?),
        liked: _b(j['liked']),
        likeCount: _i(j['like_count']),
      );
}

class Show {
  Show({
    required this.id,
    required this.title,
    required this.synopsis,
    required this.genres,
    required this.contentWarnings,
    required this.ageRating,
    this.posterUrl,
    this.bannerUrl,
    required this.episodeCount,
    required this.bookmarked,
    this.episode,
    this.episodes = const [],
    this.resumeEpisodeId,
    this.resumeNumber,
    this.positionSec,
    this.progressCompleted = false,
  });

  final String id;
  final String title;
  final String synopsis;
  final List<String> genres;
  final List<String> contentWarnings;
  final String ageRating;
  final String? posterUrl;
  final String? bannerUrl;
  final int episodeCount;
  bool bookmarked;

  /// Feed only: the episode this viewer should watch next.
  final Episode? episode;

  /// Show page only: every released episode.
  final List<Episode> episodes;

  /// Continue-watching info.
  final String? resumeEpisodeId;
  final int? resumeNumber;
  final int? positionSec;
  final bool progressCompleted;

  factory Show.fromJson(Map<String, dynamic> j) {
    final progress = j['progress'] as Map<String, dynamic>?;
    return Show(
      id: j['id'] as String,
      title: (j['title'] ?? '') as String,
      synopsis: (j['synopsis'] ?? '') as String,
      genres: _sl(j['genres']),
      contentWarnings: _sl(j['content_warnings']),
      ageRating: (j['age_rating'] ?? 'U/A 13+') as String,
      posterUrl: j['poster_url'] as String?,
      bannerUrl: j['banner_url'] as String?,
      episodeCount: _i(j['episode_count']),
      bookmarked: _b(j['bookmarked']),
      episode: j['episode'] is Map ? Episode.fromJson(Map<String, dynamic>.from(j['episode'] as Map)) : null,
      episodes: (j['episodes'] as List? ?? const [])
          .map((e) => Episode.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
      resumeEpisodeId: (j['resume_episode_id'] ?? progress?['episode_id']) as String?,
      resumeNumber: j['resume_number'] == null ? null : _i(j['resume_number']),
      positionSec: j['position_sec'] != null
          ? _i(j['position_sec'])
          : (progress?['position_sec'] == null ? null : _i(progress!['position_sec'])),
      progressCompleted: _b(progress?['completed']),
    );
  }
}

class HomeRow {
  HomeRow(this.kind, this.title, this.items);
  final String kind;
  final String title;
  final List<Show> items;

  factory HomeRow.fromJson(Map<String, dynamic> j) => HomeRow(
        j['kind'] as String,
        j['title'] as String,
        (j['items'] as List? ?? const []).map((e) => Show.fromJson(Map<String, dynamic>.from(e as Map))).toList(),
      );
}

class PlanInfo {
  PlanInfo({required this.active, this.productId, this.status, this.periodEnd});
  final bool active;
  final String? productId;
  final String? status;
  final DateTime? periodEnd;
}

class Me {
  Me({
    required this.userId,
    required this.authType,
    required this.familySafe,
    required this.isAdmin,
    required this.balance,
    required this.plan,
    required this.capLimit,
    required this.capUsed,
    required this.capLeft,
    required this.capResetsInDays,
    required this.checkinDoneToday,
    required this.checkinDay,
    required this.checkinRewards,
    required this.config,
  });

  final String userId;
  final String authType;
  final bool familySafe;
  final bool isAdmin;
  final int balance;
  final PlanInfo plan;
  final int capLimit, capUsed, capLeft, capResetsInDays;
  final bool checkinDoneToday;
  final int checkinDay;
  final List<int> checkinRewards;
  final Map<String, dynamic> config;

  bool get hasPlan => plan.active;
  bool get isGuest => authType == 'guest';
  int cfgInt(String key, int d) => _i(config[key], d);
  bool cfgBool(String key, bool d) => config[key] is bool ? config[key] as bool : d;
  int get coinsPerAd => cfgInt('coins_per_ad', 20);
  String get supportEmail => (config['support_email'] ?? '') as String;

  String planDisplayPrice(String key) {
    final v = config[key];
    if (v is Map && v['display_price'] is String) return v['display_price'] as String;
    return 'Price not set';
  }

  factory Me.fromJson(Map<String, dynamic> j) {
    final plan = Map<String, dynamic>.from(j['plan'] as Map? ?? {});
    final cap = Map<String, dynamic>.from(j['cap'] as Map? ?? {});
    final ci = Map<String, dynamic>.from(j['checkin'] as Map? ?? {});
    return Me(
      userId: j['user_id'] as String,
      authType: (j['auth_type'] ?? 'guest') as String,
      familySafe: _b(j['family_safe']),
      isAdmin: _b(j['is_admin']),
      balance: _i(j['balance']),
      plan: PlanInfo(
        active: _b(plan['active']),
        productId: plan['product_id'] as String?,
        status: plan['status'] as String?,
        periodEnd: plan['current_period_end'] == null ? null : DateTime.tryParse('${plan['current_period_end']}'),
      ),
      capLimit: _i(cap['limit'], 10),
      capUsed: _i(cap['used']),
      capLeft: _i(cap['left'], 10),
      capResetsInDays: _i(cap['resets_in_days']),
      checkinDoneToday: _b(ci['done_today']),
      checkinDay: _i(ci['day'], 1),
      checkinRewards: (ci['rewards'] as List? ?? const [20, 20, 20, 20, 20, 20, 100]).map((e) => _i(e)).toList(),
      config: Map<String, dynamic>.from(j['config'] as Map? ?? {}),
    );
  }
}

/// What start_episode / the playback function said about one episode.
class EpisodeGate {
  EpisodeGate({required this.status, this.reason, this.method, this.balance, this.capLeft, this.resetsInDays, this.adsEnabled = true});
  final String status; // ok | locked | not_found | not_ready | error
  final String? reason; // no_coins | cap_reached | needs_charge
  final String? method; // free | plan | unlocked | coins
  final int? balance;
  final int? capLeft;
  final int? resetsInDays;
  final bool adsEnabled;

  bool get ok => status == 'ok';

  factory EpisodeGate.fromJson(Map<String, dynamic> j) => EpisodeGate(
        status: (j['status'] ?? 'error') as String,
        reason: j['reason'] as String?,
        method: j['method'] as String?,
        balance: j['balance'] == null ? null : _i(j['balance']),
        capLeft: j['cap_left'] == null ? null : _i(j['cap_left']),
        resetsInDays: j['resets_in_days'] == null ? null : _i(j['resets_in_days']),
        adsEnabled: j['ads_enabled'] != false,
      );
}

class CoinEntry {
  CoinEntry(this.delta, this.reason, this.at);
  final int delta;
  final String reason;
  final DateTime at;
  factory CoinEntry.fromJson(Map<String, dynamic> j) =>
      CoinEntry(_i(j['delta']), j['reason'] as String, DateTime.parse('${j['at']}').toLocal());
}

class Ticket {
  Ticket(this.id, this.message, this.status, this.reply, this.createdAt);
  final int id;
  final String message;
  final String status;
  final String? reply;
  final DateTime createdAt;
  factory Ticket.fromJson(Map<String, dynamic> j) => Ticket(
        _i(j['id']),
        j['message'] as String,
        j['status'] as String,
        j['reply'] as String?,
        DateTime.parse('${j['created_at']}').toLocal(),
      );
}

class Playback {
  Playback(this.hlsUrl, this.thumbnailUrl, this.fetchedAt, this.ttl);
  final String hlsUrl;
  final String? thumbnailUrl;
  final DateTime fetchedAt;
  final int ttl;
  bool get fresh => DateTime.now().difference(fetchedAt).inSeconds < ttl - 300;
}

class PassPlan {
  PassPlan(this.code, this.title, this.days, this.priceInr);
  final String code;
  final String title;
  final int days;
  final num? priceInr;
  factory PassPlan.fromJson(Map<String, dynamic> j) =>
      PassPlan(j['code'] as String, j['title'] as String, _i(j['days']), j['price_inr'] as num?);
}

class PassOptions {
  PassOptions(this.upiEnabled, this.payeeName, this.plans);
  final bool upiEnabled;
  final String payeeName;
  final List<PassPlan> plans;
  factory PassOptions.fromJson(Map<String, dynamic> j) => PassOptions(
        j['upi_enabled'] == true,
        (j['payee_name'] ?? '') as String,
        (j['plans'] as List? ?? const []).map((e) => PassPlan.fromJson(Map<String, dynamic>.from(e as Map))).toList(),
      );
}

class UpiOrder {
  UpiOrder({required this.id, required this.ref, required this.planCode, required this.days, required this.amount, required this.status, this.utr});
  final String id, ref, planCode, status;
  final int days;
  final num amount;
  final String? utr;
  factory UpiOrder.fromJson(Map<String, dynamic> j) => UpiOrder(
        id: j['id'] as String,
        ref: j['ref'] as String,
        planCode: j['plan_code'] as String,
        days: _i(j['days']),
        amount: (j['amount_inr'] ?? j['amount'] ?? 0) as num,
        status: j['status'] as String,
        utr: j['utr'] as String?,
      );
}
