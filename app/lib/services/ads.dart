import 'dart:async';

import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../core/config.dart';
import 'prefs.dart';

/// AdMob. Uses Google's test ad units until real ids are passed in env.json.
/// Coins for a rewarded ad are added by the SERVER after Google calls admob-ssv;
/// the app only shows the ad and then waits for the balance to change.
class Ads {
  Ads._();
  static final I = Ads._();

  bool _ready = false;
  RewardedAd? _rewarded;
  InterstitialAd? _interstitial;
  String? _userId;
  int _lockedSinceInterstitial = 0;

  Future<void> init(String userId) async {
    _userId = userId;
    try {
      await MobileAds.instance.initialize();
      await MobileAds.instance.updateRequestConfiguration(
        RequestConfiguration(maxAdContentRating: MaxAdContentRating.t),
      );
      _ready = true;
      _loadRewarded();
      _loadInterstitial();
    } catch (_) {
      _ready = false;
    }
  }

  void _loadRewarded() {
    if (!_ready) return;
    RewardedAd.load(
      adUnitId: AppConfig.admobRewardedId,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          ad.setServerSideOptions(ServerSideVerificationOptions(userId: _userId));
          _rewarded = ad;
        },
        onAdFailedToLoad: (_) {
          _rewarded = null;
          Future<void>.delayed(const Duration(seconds: 30), _loadRewarded);
        },
      ),
    );
  }

  void _loadInterstitial() {
    if (!_ready) return;
    InterstitialAd.load(
      adUnitId: AppConfig.admobInterstitialId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) => _interstitial = ad,
        onAdFailedToLoad: (_) => _interstitial = null,
      ),
    );
  }

  bool get rewardedReady => _rewarded != null;

  /// Shows a rewarded ad. Returns true if the viewer earned the reward.
  Future<bool> showRewarded() async {
    final ad = _rewarded;
    if (ad == null) {
      _loadRewarded();
      return false;
    }
    _rewarded = null;
    final done = Completer<bool>();
    var earned = false;
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (a) {
        a.dispose();
        _loadRewarded();
        if (!done.isCompleted) done.complete(earned);
      },
      onAdFailedToShowFullScreenContent: (a, _) {
        a.dispose();
        _loadRewarded();
        if (!done.isCompleted) done.complete(false);
      },
    );
    await ad.show(onUserEarnedReward: (_, _) {
      earned = true;
      Prefs.I.lastRewardedAt = DateTime.now();
    });
    return done.future;
  }

  /// Called when the viewer moves to the next episode (never during one).
  /// Shows an interstitial every [everyN] locked episodes for free users,
  /// and skips it right after a rewarded ad when [skipAfterRewarded] is on.
  Future<void> maybeBetweenEpisodes({
    required bool adsEnabled,
    required bool nextIsLocked,
    required int everyN,
    required bool skipAfterRewarded,
  }) async {
    if (!adsEnabled || !nextIsLocked || everyN <= 0) return;
    _lockedSinceInterstitial++;
    if (_lockedSinceInterstitial < everyN) return;
    final last = Prefs.I.lastRewardedAt;
    if (skipAfterRewarded && last != null && DateTime.now().difference(last) < const Duration(minutes: 3)) {
      Prefs.I.lastRewardedAt = null;
      _lockedSinceInterstitial = 0;
      return;
    }
    final ad = _interstitial;
    if (ad == null) {
      _loadInterstitial();
      return;
    }
    _interstitial = null;
    _lockedSinceInterstitial = 0;
    final done = Completer<void>();
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (a) {
        a.dispose();
        _loadInterstitial();
        if (!done.isCompleted) done.complete();
      },
      onAdFailedToShowFullScreenContent: (a, _) {
        a.dispose();
        _loadInterstitial();
        if (!done.isCompleted) done.complete();
      },
    );
    await ad.show();
    return done.future;
  }
}
