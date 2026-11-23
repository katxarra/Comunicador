import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../communication/providers/communication_providers.dart';
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
    appBar: AppBar(title: const Text('Touch & display settings')),
    body: ListView(padding: const EdgeInsets.all(16), children: [
      SwitchListTile(
        title: const Text('Tap on release'),
        subtitle: const Text('Preference placeholder: release-based selection remains to be implemented.'),
        value: ref.watch(tapOnReleaseProvider),
        onChanged: (v) => ref.read(tapOnReleaseProvider.notifier).state = v,
      ),
      const SizedBox(height: 12),
      Text('Hold delay: ${ref.watch(holdDelayProvider)} ms'),
      Slider(min: 0, max: 1000, divisions: 20, value: ref.watch(holdDelayProvider).toDouble(),
        label: '${ref.watch(holdDelayProvider)} ms',
        onChanged: (v) => ref.read(holdDelayProvider.notifier).state = v.round()),
      const ListTile(leading: Icon(Icons.offline_bolt), title: Text('Offline operation'),
        subtitle: Text('Boards remain on-device. Download Android English and Spanish offline TTS voices.')),
    ]),
  );
}
