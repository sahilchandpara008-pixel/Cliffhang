import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/theme.dart';
import '../../data/state.dart';
import '../../widgets/common.dart';

/// Grievance officer details (IT Rules 2021), set in Admin > Settings.
class GrievanceScreen extends ConsumerWidget {
  const GrievanceScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.pal;
    final me = ref.watch(meProvider).value;
    final g = me?.config['grievance_officer'];
    final m = g is Map ? g : const {};
    final name = '${m['name'] ?? ''}';
    final email = '${m['email'] ?? ''}';
    final address = '${m['address'] ?? ''}';
    return Scaffold(
      appBar: AppBar(title: const Text('Grievance officer')),
      body: ListView(padding: const EdgeInsets.all(20), children: [
        Text(
          'Under the Information Technology (Intermediary Guidelines and Digital Media Ethics Code) Rules, 2021, you can raise a complaint about content on Cliffhang with our grievance officer. We acknowledge complaints within 24 hours and resolve them within 15 days.',
          style: body(14, color: p.muted, height: 1.55),
        ),
        const SizedBox(height: 20),
        Panel(
          child: name.isEmpty && email.isEmpty
              ? Text('Details will be published here before launch.', style: body(14, color: p.muted))
              : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  if (name.isNotEmpty) Text(name, style: heading(16, color: p.text)),
                  if (address.isNotEmpty) ...[const SizedBox(height: 6), Text(address, style: body(13, color: p.muted, height: 1.45))],
                  if (email.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: () => launchUrl(Uri(scheme: 'mailto', path: email)),
                      icon: const Icon(Icons.mail_outline_rounded),
                      label: Text(email),
                    ),
                  ],
                ]),
        ),
      ]),
    );
  }
}
