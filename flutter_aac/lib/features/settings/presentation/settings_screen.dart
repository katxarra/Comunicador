import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../communication/providers/communication_providers.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
    appBar: AppBar(title: const Text('Touch & display settings')),
    body: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SwitchListTile(
          title: const Text('Tap on release'),
          subtitle: const Text(
            'Slide across the grid and activate the button under your finger when you lift.',
          ),
          value: ref.watch(tapOnReleaseProvider),
          onChanged: (value) {
            ref.read(tapOnReleaseProvider.notifier).state = value;
            unawaited(AppDatabase.instance.saveSetting('tap_on_release', value ? '1' : '0'));
          },
        ),
        const SizedBox(height: 12),
        Text('Hold delay / tap debounce: ${ref.watch(holdDelayProvider)} ms'),
        Slider(
          min: 0,
          max: 1000,
          divisions: 20,
          value: ref.watch(holdDelayProvider).toDouble(),
          label: '${ref.watch(holdDelayProvider)} ms',
          onChanged: (value) {
            final milliseconds = value.round();
            ref.read(holdDelayProvider.notifier).state = milliseconds;
            unawaited(AppDatabase.instance.saveSetting('hold_delay_ms', milliseconds.toString()));
          },
        ),
        const Text(
          'After a button activates, repeated contacts inside this interval are ignored. '
          'Set to 0 ms to turn debounce off.',
        ),
        const SizedBox(height: 20),
        const ListTile(
          leading: Icon(Icons.offline_bolt),
          title: Text('Offline operation'),
          subtitle: Text(
            'Boards, button text, custom photos and these preferences stay on this tablet. '
            'Download Android English and Spanish offline speech voices before disconnecting.',
          ),
        ),
      ],
    ),
  );
}
