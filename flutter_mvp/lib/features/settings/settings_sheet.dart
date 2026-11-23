import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers.dart';

class SettingsSheet extends ConsumerWidget {
  const SettingsSheet({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(appSettingsProvider);
    return SafeArea(child: Padding(
      padding: const EdgeInsets.all(20),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Touch accommodations', style: Theme.of(context).textTheme.titleLarge),
        SwitchListTile(
          title: const Text('Tap on release'),
          subtitle: const Text('Trigger a button when the finger lifts'),
          value: settings.tapOnRelease,
          onChanged: (v) => ref.read(appSettingsProvider.notifier).state = settings.copyWith(tapOnRelease: v),
        ),
        ListTile(
          title: const Text('Hold delay'),
          subtitle: Text('${settings.holdDelayMs} ms'),
          trailing: SizedBox(width: 150, child: Slider(
            min: 0, max: 1000, divisions: 20, value: settings.holdDelayMs.toDouble(),
            onChanged: (v) => ref.read(appSettingsProvider.notifier).state = settings.copyWith(holdDelayMs: v.round()),
          )),
        ),
        const SizedBox(height: 8),
        const Text('Offline TTS uses voices installed on this Android tablet. Install English (US) and Spanish (Spain) voice data in Android settings.'),
      ]),
    ));
  }
}
