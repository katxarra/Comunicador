import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../communication/providers/communication_providers.dart';
import '../../caregiver/services/caregiver_auth_service.dart';
import '../services/kiosk_mode_service.dart';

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

  Future<void> _manageKiosk(BuildContext context) async {
    final auth = CaregiverAuthService.instance;
    if (!await auth.hasPin()) {
      if (!context.mounted) return;
      await _changeCaregiverPin(context);
      return;
    }

    final remaining = await auth.lockoutRemaining();
    if (!context.mounted) return;
    if (remaining != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Caregiver access is locked for ${remaining.inSeconds + 1} seconds.')),
      );
      return;
    }

    final pin = await _askPin(
      context,
      title: 'Caregiver verification',
      label: 'Enter caregiver PIN to change kiosk mode',
    );
    if (pin == null || !context.mounted) return;
    if (!await auth.verifyPin(pin)) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Incorrect PIN')),
      );
      return;
    }

    final kiosk = KioskModeService.instance;
    try {
      final owner = await kiosk.isDeviceOwner();
      if (!context.mounted) return;
      if (!owner) {
        await showDialog<void>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: const Text('Kiosk setup required'),
            content: const SingleChildScrollView(
              child: Text(
                'This tablet is not provisioned as Device Owner, so Android will not allow the app to pin itself securely. '
                'Provisioning normally requires a factory-reset or newly prepared tablet before normal setup is completed. '
                'After setup, connect ADB and run:\n\n'
                'adb shell dpm set-device-owner com.example.offline_aac/.AacDeviceAdminReceiver\n\n'
                'Do not run this on a tablet you cannot safely reset. Back up its data first. '
                'Then reopen this screen and enable kiosk mode. The app cannot grant itself Device Owner privileges.',
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('Close'),
              ),
            ],
          ),
        );
        return;
      }

      final active = await kiosk.isLockTaskActive();
      if (!context.mounted) return;
      final confirm = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(active ? 'Exit kiosk mode?' : 'Enable kiosk mode?'),
          content: Text(
            active
                ? 'This will release the tablet from the AAC-only lock so the caregiver can use Android normally.'
                : 'The tablet will be restricted to this AAC app. A caregiver can return here and enter the PIN to exit.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: Text(active ? 'Exit kiosk' : 'Enable kiosk'),
            ),
          ],
        ),
      );
      if (confirm != true || !context.mounted) return;
      if (active) {
        await kiosk.disable();
      } else {
        await kiosk.enable();
      }
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(active ? 'Kiosk mode disabled' : 'Kiosk mode enabled')),
      );
    } on PlatformException catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message ?? 'Unable to change kiosk mode')),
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
          leading: const Icon(Icons.tablet_android),
          title: const Text('Kiosk mode'),
          subtitle: const Text(
            'Restrict this tablet to the AAC app. Requires Android Device Owner provisioning and caregiver PIN verification.',
          ),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => _manageKiosk(context),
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
      ],
    ),
  );
}
