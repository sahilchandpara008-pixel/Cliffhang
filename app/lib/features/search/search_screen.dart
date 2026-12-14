import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme.dart';
import '../../data/models.dart';
import '../../data/state.dart';
import '../../widgets/common.dart';

class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key, this.initial});
  final String? initial;
  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  late final _q = TextEditingController(text: widget.initial ?? '');
  Timer? _debounce;
  List<Show>? _results;
  bool _loading = false;

  static const _suggestions = ['Romance', 'Revenge', 'Family', 'Thriller', 'Comedy', 'Mystery', 'CEO', 'Village'];

  @override
  void initState() {
    super.initState();
    if ((widget.initial ?? '').isNotEmpty) _run(widget.initial!);
  }

  void _changed(String v) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () => _run(v));
  }

  Future<void> _run(String v) async {
    if (v.trim().length < 2) {
      setState(() => _results = null);
      return;
    }
    setState(() => _loading = true);
    try {
      final r = await ref.read(apiProvider).search(v.trim());
      ref.read(apiProvider).log('search', props: {'q': v.trim()}).ignore();
      if (mounted) setState(() => _results = r);
    } catch (_) {
      if (mounted) setState(() => _results = const []);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _q.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Padding(
          padding: const EdgeInsets.only(right: 16),
          child: TextField(
            controller: _q,
            autofocus: (widget.initial ?? '').isEmpty,
            onChanged: _changed,
            textInputAction: TextInputAction.search,
            onSubmitted: _run,
            style: body(15, color: p.text),
            decoration: InputDecoration(
              hintText: 'Search shows and genres',
              prefixIcon: Icon(Icons.search_rounded, color: p.faint),
              suffixIcon: _q.text.isEmpty
                  ? null
                  : IconButton(
                      icon: Icon(Icons.close_rounded, color: p.faint),
                      onPressed: () {
                        _q.clear();
                        setState(() => _results = null);
                      },
                    ),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(25), borderSide: BorderSide.none),
              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(25), borderSide: BorderSide.none),
              contentPadding: const EdgeInsets.symmetric(vertical: 12),
            ),
          ),
        ),
      ),
      body: _loading
          ? const Loading()
          : _results == null
              ? ListView(padding: const EdgeInsets.all(20), children: [
                  Text('Popular searches', style: heading(16, color: p.text)),
                  const SizedBox(height: 12),
                  Wrap(spacing: 8, runSpacing: 10, children: [
                    for (final s in _suggestions)
                      GenreChip(s, onTap: () {
                        _q.text = s;
                        _run(s);
                      }),
                  ]),
                ])
              : _results!.isEmpty
                  ? const EmptyState(icon: Icons.search_off_rounded, title: 'No matches', message: 'Try another title or a genre like Romance.')
                  : GridView.builder(
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 3,
                        childAspectRatio: 0.52,
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 16,
                      ),
                      itemCount: _results!.length,
                      itemBuilder: (_, i) => LayoutBuilder(
                        builder: (_, c) => GestureDetector(
                          onTap: () => context.push('/show/${_results![i].id}'),
                          child: AbsorbPointer(child: PosterCard(show: _results![i], width: c.maxWidth)),
                        ),
                      ),
                    ),
    );
  }
}
