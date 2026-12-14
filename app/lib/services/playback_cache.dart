import '../data/api.dart';
import '../data/models.dart';

/// Keeps signed video links for a few hours so swiping back does not ask the server again.
class PlaybackCache {
  PlaybackCache._();
  static final I = PlaybackCache._();
  final _cache = <String, Playback>{};
  final _inflight = <String, Future<Playback>>{};

  Future<Playback> get(Api api, String episodeId) {
    final hit = _cache[episodeId];
    if (hit != null && hit.fresh) return Future.value(hit);
    return _inflight[episodeId] ??= api.playback(episodeId).then((p) {
      _cache[episodeId] = p;
      return p;
    }).whenComplete(() => _inflight.remove(episodeId));
  }

  void forget(String episodeId) => _cache.remove(episodeId);
  void clear() => _cache.clear();
}
