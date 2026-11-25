import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../communication/providers/communication_providers.dart';
import '../../caregiver/services/caregiver_auth_service.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  Future<void> _changeCaregiverPin(BuildContext context) async {
    final auth = CaregiverAuthService.instance;
    if (await auth.hasPin()) {
      final remaining = await auth.lockoutRemaining();
      if (!context.mounted) return;
      if (remaining != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'PIN changes are locked. Try again in ${remaining.inSeconds + 1} seconds.',
            ),
          ),
        );
        return;
      }
      final current = await _askPin(
        context,
        title: 'Verify caregiver PIN',
        label: 'Enter your current PIN',
      );
      if (current == null || !context.mounted) return;
      if (!await auth.verifyPin(current)) {
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Incorrect PIN')),
        );
        return;
      }
    }

    if (!context.mounted) return;
    final next = await _askPin(
      context,
      title: 'Set new caregiver PIN',
      label: 'Choose 6–8 digits',
    );
    if (next == null || !context.mounted) return;
    final confirmation = await _askPin(
      context,
      title: 'Confirm new caregiver PIN',
      label: 'Enter the new PIN again',
    );
    if (confirmation == null || !context.mounted) return;
    if (next != confirmation) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('PINs do not match')),
      );
      return;
    }
    try {
      await auth.setPin(next);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Caregiver PIN updated')),
      );
    } on ArgumentError catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message?.toString() ?? 'Invalid PIN')),
      );
    }
  }

  Future<String?> _askPin(
    BuildContext context, {
    required String title,
    required String label,
  }) async {
    final controller = TextEditingController();
    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: controller,
          autofocus: true,
          keyboardType: TextInputType.number,
          obscureText: true,
          maxLength: 8,
          decoration: InputDecoration(labelText: label),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, controller.text),
            child: const Text('Continue'),
          ),
        ],
      ),
    );
    controller.dispose();
    return result;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
    appBar: AppBar(title: const Text('Touch & display settings')),
    body: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // The board labels are bilingual, but the language was previously only
        // readable from the database, so Spanish could never be selected.
        ListTile(
          leading: const Icon(Icons.translate),
          title: const Text('Language / Idioma'),
          subtitle: const Text(
            'Words on the board speak and display in this language.',
          ),
          trailing: SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'en', label: Text('EN')),
              ButtonSegment(value: 'es', label: Text('ES')),
            ],
            selected: {ref.watch(languageProvider)},
            onSelectionChanged: (selection) {
              final language = selection.first;
              ref.read(languageProvider.notifier).state = language;
              unawaited(
                AppDatabase.instance.saveSetting('language', language),
              );
            },
          ),
        ),
        const Divider(),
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
        ListTile(
          leading: const Icon(Icons.lock_outline),
          title: const Text('Caregiver PIN'),
          subtitle: const Text(
            'Set or change the PIN used to protect board editing.',
          ),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => _changeCaregiverPin(context),
        ),
        const SizedBox(height: 12),
        ListTile(
          leading: const Icon(Icons.restart_alt),
          title: const Text('Restore starter boards'),
          subtitle: const Text(
            'Replace the boards on this tablet with the bundled 7x8 core vocabulary. '
            'Caregiver-made buttons are removed; exported backups can restore them.',
          ),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => _restoreStarterBoards(context, ref),
        ),
        const SizedBox(height: 12),
        const ListTile(
          leading: Icon(Icons.offline_bolt),
          title: Text('Offline operation'),
          subtitle: Text(
            'Boards, button text, custom photos and these preferences stay on this tablet. '
            'Download Android English and Spanish offline speech voices before disconnecting.',
          ),
        ),
        const ListTile(
          leading: Icon(Icons.image_outlined),
          title: Text('Pictograms'),
          subtitle: Text(
            'Symbols by ARASAAC (Gobierno de Aragon), CC BY-NC-SA 4.0. '
            'They are bundled in the app and never downloaded at runtime.',
          ),
        ),
      ],
    ),
  );

  /// True when the caregiver proved identity. Restoring starter boards erases
  /// every custom board, so a child tapping through Settings must not reach it.
  Future<bool> _confirmCaregiverPin(BuildContext context) async {
    final auth = CaregiverAuthService.instance;
    if (!await auth.hasPin()) return true;
    final remaining = await auth.lockoutRemaining();
    if (!context.mounted) return false;
    if (remaining != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Settings are locked. Try again in ${remaining.inSeconds + 1} seconds.',
          ),
        ),
      );
      return false;
    }
    final pin = await _askPin(
      context,
      title: 'Caregiver PIN required',
      label: 'Enter your PIN to replace all boards',
    );
    if (pin == null || !context.mounted) return false;
    final valid = await auth.verifyPin(pin);
    if (!context.mounted) return false;
    if (!valid) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Incorrect PIN')),
      );
    }
    return valid;
  }

  Future<void> _restoreStarterBoards(BuildContext context, WidgetRef ref) async {
    if (!await _confirmCaregiverPin(context)) return;
    if (!context.mounted) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Replace all boards?'),
        content: const Text(
          'Every board and button on this tablet will be replaced by the starter vocabulary. '
          'This cannot be undone unless you exported a backup.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Restore starter boards'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    await AppDatabase.instance.resetToStarterBoards();
    ref.invalidate(boardsProvider);
    ref.invalidate(buttonsProvider);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Starter boards restored')),
    );
  }
}
