import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../features/feed/feed_screen.dart';
import '../features/home/home_screen.dart';
import '../features/me/help_screen.dart';
import '../features/me/info_screen.dart';
import '../features/me/me_screen.dart';
import '../features/me/theme_screen.dart';
import '../features/mylist/mylist_screen.dart';
import '../features/plans/pay_status_screen.dart';
import '../features/plans/plans_screen.dart';
import '../features/player/player_screen.dart';
import '../features/rewards/coin_history_screen.dart';
import '../features/rewards/rewards_screen.dart';
import '../features/search/search_screen.dart';
import '../features/shell/shell.dart';
import '../features/show/show_screen.dart';
import '../features/splash/splash_screen.dart';

final rootKey = GlobalKey<NavigatorState>();

CustomTransitionPage<void> _fade(Widget child, GoRouterState s) => CustomTransitionPage(
      key: s.pageKey,
      child: child,
      transitionsBuilder: (_, a, _, c) => FadeTransition(opacity: a, child: c),
    );

final appRouter = GoRouter(
  navigatorKey: rootKey,
  initialLocation: '/splash',
  routes: [
    GoRoute(path: '/splash', pageBuilder: (_, s) => _fade(const SplashScreen(), s)),
    StatefulShellRoute.indexedStack(
      builder: (context, state, shell) => AppShell(shell: shell),
      branches: [
        StatefulShellBranch(routes: [GoRoute(path: '/feed', pageBuilder: (_, s) => _fade(const FeedScreen(), s))]),
        StatefulShellBranch(routes: [GoRoute(path: '/discover', builder: (_, _) => const HomeScreen())]),
        StatefulShellBranch(routes: [GoRoute(path: '/rewards', builder: (_, _) => const RewardsScreen())]),
        StatefulShellBranch(routes: [GoRoute(path: '/list', builder: (_, _) => const MyListScreen())]),
        StatefulShellBranch(routes: [GoRoute(path: '/me', builder: (_, _) => const MeScreen())]),
      ],
    ),
    GoRoute(
      path: '/show/:id',
      parentNavigatorKey: rootKey,
      builder: (_, s) => ShowScreen(showId: s.pathParameters['id']!),
    ),
    GoRoute(
      path: '/play/:showId',
      parentNavigatorKey: rootKey,
      pageBuilder: (_, s) => _fade(
        PlayerScreen(
          showId: s.pathParameters['showId']!,
          startNumber: int.tryParse(s.uri.queryParameters['ep'] ?? '') ?? 1,
        ),
        s,
      ),
    ),
    GoRoute(path: '/search', parentNavigatorKey: rootKey, builder: (_, s) => SearchScreen(initial: s.uri.queryParameters['q'])),
    GoRoute(path: '/plans', parentNavigatorKey: rootKey, builder: (_, _) => const PlansScreen()),
    GoRoute(
      path: '/pay/:orderId',
      parentNavigatorKey: rootKey,
      builder: (_, s) => PayStatusScreen(orderId: s.pathParameters['orderId']!, noApp: s.uri.queryParameters['noapp'] == '1'),
    ),
    GoRoute(path: '/settings/theme', parentNavigatorKey: rootKey, builder: (_, _) => const ThemeScreen()),
    GoRoute(path: '/coins', parentNavigatorKey: rootKey, builder: (_, _) => const CoinHistoryScreen()),
    GoRoute(path: '/help', parentNavigatorKey: rootKey, builder: (_, _) => const HelpScreen()),
    GoRoute(path: '/grievance', parentNavigatorKey: rootKey, builder: (_, _) => const GrievanceScreen()),
  ],
);
