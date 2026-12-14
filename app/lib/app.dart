import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'core/config.dart';
import 'core/router.dart';
import 'core/theme.dart';
import 'data/settings.dart';

class CliffhangApp extends ConsumerWidget {
  const CliffhangApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mode = ref.watch(themeModeProvider);
    if (!AppConfig.isConfigured) {
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: lightTheme,
        darkTheme: darkTheme,
        themeMode: mode,
        home: const _MissingConfig(),
      );
    }
    return MaterialApp.router(
      title: 'Cliffhang',
      debugShowCheckedModeBanner: false,
      theme: lightTheme,
      darkTheme: darkTheme,
      themeMode: mode,
      routerConfig: appRouter,
    );
  }
}

class _MissingConfig extends StatelessWidget {
  const _MissingConfig();
  @override
  Widget build(BuildContext context) => Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              'Supabase keys are missing.\nRun with: flutter run --dart-define-from-file=env.json',
              textAlign: TextAlign.center,
              style: body(15, color: context.pal.muted),
            ),
          ),
        ),
      );
}
