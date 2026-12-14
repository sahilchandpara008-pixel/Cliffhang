import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'api.dart';
import 'models.dart';

final apiProvider = Provider<Api>((ref) => Api.instance);

/// Who I am: coins, plan, cap, check-in. Refresh after anything that changes them.
class MeNotifier extends AsyncNotifier<Me> {
  @override
  Future<Me> build() => ref.read(apiProvider).me();

  Future<Me> refresh() async {
    final me = await ref.read(apiProvider).me();
    state = AsyncData(me);
    return me;
  }

  void set(Me me) => state = AsyncData(me);

  /// After a rewarded ad or a plan purchase the server is told by Google/RevenueCat,
  /// not by the app. Poll until the change shows up (or give up quietly).
  Future<Me?> waitFor(bool Function(Me me) done, {Duration timeout = const Duration(seconds: 20)}) async {
    final end = DateTime.now().add(timeout);
    while (DateTime.now().isBefore(end)) {
      await Future<void>.delayed(const Duration(milliseconds: 1500));
      try {
        final me = await refresh();
        if (done(me)) return me;
      } catch (_) {}
    }
    return null;
  }
}

final meProvider = AsyncNotifierProvider<MeNotifier, Me>(MeNotifier.new);

final homeProvider = FutureProvider.autoDispose<List<HomeRow>>((ref) => ref.read(apiProvider).home());
final showProvider = FutureProvider.autoDispose.family<Show?, String>((ref, id) => ref.read(apiProvider).show(id));
final myListProvider = FutureProvider.autoDispose<List<Show>>((ref) => ref.read(apiProvider).myList());
final historyProvider = FutureProvider.autoDispose<List<Show>>((ref) => ref.read(apiProvider).history());
final coinHistoryProvider = FutureProvider.autoDispose<List<CoinEntry>>((ref) => ref.read(apiProvider).coinHistory());
final ticketsProvider = FutureProvider.autoDispose<List<Ticket>>((ref) => ref.read(apiProvider).myTickets());
