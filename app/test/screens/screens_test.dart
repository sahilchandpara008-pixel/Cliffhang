// Renders the main screens with sample data in light and dark, so the design can be
// reviewed as pictures. Run: flutter test test/screens --update-goldens
// The pictures land in test/screens/goldens/.
import 'dart:convert';

import 'package:cliffhang/core/theme.dart';
import 'package:cliffhang/data/api.dart';
import 'package:cliffhang/data/models.dart';
import 'package:cliffhang/data/state.dart';
import 'package:cliffhang/features/home/home_screen.dart';
import 'package:cliffhang/features/me/me_screen.dart';
import 'package:cliffhang/features/me/theme_screen.dart';
import 'package:cliffhang/features/mylist/mylist_screen.dart';
import 'package:cliffhang/features/plans/plans_screen.dart';
import 'package:cliffhang/features/player/overlays.dart';
import 'package:cliffhang/features/player/unlock_sheet.dart';
import 'package:cliffhang/features/rewards/rewards_screen.dart';
import 'package:cliffhang/features/show/show_screen.dart';
import 'package:cliffhang/services/prefs.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

Map<String, dynamic> _ep(String show, int n, {String access = 'free', bool locked = false}) => {
      'id': '$show-e$n', 'show_id': show, 'number': n, 'title': 'Episode $n', 'duration_sec': 150 + n * 7,
      'is_locked': locked, 'price': 20, 'access': access, 'liked': false, 'like_count': 120 + n,
    };

Map<String, dynamic> _show(String id, String title, List<String> genres, {int eps = 40}) => {
      'id': id, 'title': title, 'genres': genres, 'age_rating': 'U/A 13+', 'episode_count': eps,
      'synopsis': 'A small-town teacher finds a letter that should never have reached her, and a family secret starts to unravel one night at a time.',
      'content_warnings': <String>[], 'bookmarked': false,
    };

final _shows = [
  _show('s1', 'Aakhri Chitthi', ['Drama', 'Family']),
  _show('s2', 'Mumbai Ki Raatein', ['Romance']),
  _show('s3', 'Teesra Darwaza', ['Thriller', 'Mystery']),
  _show('s4', 'Pehli Barish', ['Romance', 'Drama']),
  _show('s5', 'Dhokebaaz', ['Crime']),
];

class FakeApi implements Api {
  @override
  Future<Me> me() async => Me.fromJson({
        'user_id': 'u1', 'auth_type': 'guest', 'family_safe': false, 'is_admin': false, 'balance': 140,
        'plan': {'active': false}, 'cap': {'limit': 10, 'used': 3, 'left': 7, 'resets_in_days': 17},
        'checkin': {'done_today': false, 'day': 3, 'rewards': [20, 20, 20, 20, 20, 20, 100]},
        'config': {'coins_per_ad': 20, 'support_email': 'support@example.com',
          'plan_weekly': {'display_price': '₹49 / week'}, 'plan_monthly': {'display_price': '₹149 / month'}},
      });
  @override
  Future<List<HomeRow>> home() async => [
        HomeRow.fromJson({'kind': 'featured', 'title': 'Featured', 'items': _shows.take(3).toList()}),
        HomeRow.fromJson({'kind': 'continue', 'title': 'Continue watching', 'items': [
          {..._shows[1], 'resume_number': 7, 'position_sec': 60}
        ]}),
        HomeRow.fromJson({'kind': 'trending', 'title': 'Trending now', 'items': _shows}),
        HomeRow.fromJson({'kind': 'shelf', 'title': 'New this week', 'items': _shows.reversed.toList()}),
      ];
  @override
  Future<Show?> show(String id) async => Show.fromJson({
        ..._shows.first,
        'episodes': [
          for (var i = 1; i <= 14; i++) _ep('s1', i, access: i <= 10 ? 'free' : 'locked', locked: i > 10),
        ],
      });
  @override
  Future<List<Show>> myList() async => _shows.take(4).map(Show.fromJson).toList();
  @override
  Future<List<Show>> history() async => [Show.fromJson({..._shows[2], 'resume_number': 4})];
  @override
  Future<List<CoinEntry>> coinHistory() async => [
        CoinEntry(20, 'checkin', DateTime(2026, 12, 14, 9)),
        CoinEntry(20, 'rewarded_ad', DateTime(2026, 12, 13, 21)),
        CoinEntry(-20, 'unlock', DateTime(2026, 12, 13, 20)),
      ];
  @override
  Future<void> log(String name, {String? showId, String? episodeId, Map<String, dynamic>? props}) async {}
  @override
  Future<PassOptions> passOptions() async => PassOptions.fromJson({
        'upi_enabled': true, 'payee_name': 'Cliffhang',
        'plans': [
          {'code': 'weekly', 'title': 'Weekly pass', 'days': 7, 'price_inr': 49},
          {'code': 'monthly', 'title': 'Monthly pass', 'days': 30, 'price_inr': 149},
        ],
      });
  @override
  dynamic noSuchMethod(Invocation i) => Future.value();
}

Future<void> _loadFonts() async {
  final manifest = json.decode(await rootBundle.loadString('FontManifest.json')) as List;
  for (final f in manifest.cast<Map<String, dynamic>>()) {
    final loader = FontLoader(f['family'] as String);
    for (final a in (f['fonts'] as List).cast<Map<String, dynamic>>()) {
      loader.addFont(rootBundle.load(a['asset'] as String));
    }
    await loader.load();
  }
}

Widget _app(Widget screen, Palette p) {
  final router = GoRouter(routes: [GoRoute(path: '/', builder: (_, _) => screen)]);
  return ProviderScope(
    overrides: [apiProvider.overrideWithValue(FakeApi())],
    child: MaterialApp.router(
      debugShowCheckedModeBanner: false,
      theme: buildTheme(p),
      routerConfig: router,
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final m = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  m.setMockMethodCallHandler(const MethodChannel('flutter.baseflow.com/permissions/methods'), (_) async => 0);
  m.setMockMethodCallHandler(const MethodChannel('dev.fluttercommunity.plus/package_info'),
      (_) async => {'appName': 'Cliffhang', 'packageName': 'com.cliffhang.app', 'version': '1.0.0', 'buildNumber': '1'});

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await Prefs.init();
    await _loadFonts();
  });

  final screens = <String, Widget Function()>{
    'discover': () => const HomeScreen(),
    'show': () => const ShowScreen(showId: 's1'),
    'rewards': () => const RewardsScreen(),
    'mylist': () => const MyListScreen(),
    'me': () => const MeScreen(),
    'theme': () => const ThemeScreen(),
    'plans': () => const PlansScreen(),
    'video': () => const _VideoMock(),
    'unlock': () => const _UnlockHost(),
  };

  for (final e in screens.entries) {
    for (final p in [Palette.dark, Palette.light]) {
      final name = '${e.key}_${p.isDark ? 'dark' : 'light'}';
      testWidgets(name, (t) async {
        t.view.physicalSize = const Size(1080, 2340);
        t.view.devicePixelRatio = 2.75;
        addTearDown(t.view.reset);
        await t.pumpWidget(_app(e.value(), p));
        for (var i = 0; i < 6; i++) {
          await t.pump(const Duration(milliseconds: 200));
        }
        await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/$name.png'));
      });
    }
  }
}

Show _lockedShow() => Show.fromJson({..._shows.first, 'episodes': [_ep('s1', 11, access: 'locked', locked: true)]});

/// The For You / player overlay on top of a stand-in video frame.
class _VideoMock extends ConsumerWidget {
  const _VideoMock();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = Show.fromJson({..._shows.first, 'episode': _ep('s1', 3)});
    return Theme(
      data: darkTheme,
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Stack(fit: StackFit.expand, children: [
          const DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(
              colors: [Color(0xFF3A2D5C), Color(0xFF1A1428), Color(0xFF07050C)],
              begin: Alignment.topCenter, end: Alignment.bottomCenter))),
          Positioned(right: 8, bottom: 140, child: ActionRail(show: s, episode: s.episode!, onEpisodes: () {})),
          Positioned(left: 0, right: 80, bottom: 24, child: ShowInfo(show: s, episode: s.episode!)),
        ]),
      ),
    );
  }
}

class _UnlockHost extends ConsumerStatefulWidget {
  const _UnlockHost();
  @override
  ConsumerState<_UnlockHost> createState() => _UnlockHostState();
}

class _UnlockHostState extends ConsumerState<_UnlockHost> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final s = _lockedShow();
      showUnlockSheet(context, ref, s, s.episodes.first);
    });
  }

  @override
  Widget build(BuildContext context) => const Scaffold(backgroundColor: Colors.black);
}
