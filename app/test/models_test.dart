import 'package:cliffhang/core/format.dart';
import 'package:cliffhang/data/models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Me parses get_me', () {
    final me = Me.fromJson({
      'user_id': 'u1',
      'auth_type': 'guest',
      'balance': 40,
      'plan': {'active': false},
      'cap': {'limit': 10, 'used': 3, 'left': 7, 'resets_in_days': 17},
      'checkin': {'done_today': false, 'day': 3, 'rewards': [20, 20, 20, 20, 20, 20, 100]},
      'config': {'coins_per_ad': 20, 'plan_weekly': {'display_price': 'PRICE NOT SET'}},
    });
    expect(me.balance, 40);
    expect(me.capLeft, 7);
    expect(me.checkinRewards.last, 100);
    expect(me.coinsPerAd, 20);
    expect(me.planDisplayPrice('plan_weekly'), 'PRICE NOT SET');
    expect(me.isGuest, isTrue);
  });

  test('Feed card parses with next episode and access', () {
    final s = Show.fromJson({
      'id': 's1',
      'title': 'Rani Ka Raaz',
      'genres': ['Romance'],
      'episode_count': 42,
      'bookmarked': true,
      'episode': {'id': 'e11', 'show_id': 's1', 'number': 11, 'is_locked': true, 'price': 20, 'access': 'locked', 'liked': false, 'like_count': 1200},
    });
    expect(s.episode!.access, Access.locked);
    expect(s.episode!.canPlay, isFalse);
    expect(s.bookmarked, isTrue);
  });

  test('EpisodeGate reasons', () {
    final g = EpisodeGate.fromJson({'status': 'locked', 'reason': 'cap_reached', 'cap_left': 0});
    expect(g.ok, isFalse);
    expect(g.reason, 'cap_reached');
  });

  test('compact counts', () {
    expect(compactCount(950), '950');
    expect(compactCount(1200), '1.2K');
    expect(compactCount(250000), '2.5L');
  });
}
