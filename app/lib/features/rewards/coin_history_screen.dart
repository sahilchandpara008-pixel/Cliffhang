import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/state.dart';
import '../../widgets/common.dart';
import 'rewards_screen.dart';

class CoinHistoryScreen extends ConsumerWidget {
  const CoinHistoryScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
        appBar: AppBar(title: const Text('Coin history')),
        body: ref.watch(coinHistoryProvider).when(
              loading: () => const Loading(),
              error: (_, _) => ErrorView(onRetry: () => ref.invalidate(coinHistoryProvider)),
              data: (items) => items.isEmpty
                  ? const EmptyState(icon: Icons.bolt_rounded, title: 'No coins yet', message: 'Check in or watch an ad on the Rewards tab to earn coins.')
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
                      itemCount: items.length,
                      itemBuilder: (_, i) => CoinRow(entry: items[i]),
                    ),
            ),
      );
}
