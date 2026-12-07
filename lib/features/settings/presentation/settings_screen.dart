import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/i18n/strings.dart';
import '../../../core/theme/aac_metrics.dart';
import '../../communication/providers/communication_providers.dart';
import '../../communication/services/speech_service.dart';
import '../../caregiver/services/caregiver_auth_service.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  Future<void> _changeCaregiverPin(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final language = ref.read(languageProvider);
    final auth = CaregiverAuthService.instance;
    if (await auth.hasPin()) {
      final remaining = await auth.lockoutRemaining();
      if (!context.mounted) return;
      if (remaining != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              trArgs(
                language,
                'PIN changes are locked. Try again in {n} seconds.',
                {'n': '${remaining.inSeconds + 1}'},
              ),
            ),
          ),
        );
        return;
      }
      final current = await _askPin(
        context,
        language: language,
        title: tr(language, 'Verify caregiver PIN'),
        label: tr(language, 'Enter your current PIN'),
      );
      if (current == null || !context.mounted) return;
      if (!await auth.verifyPin(current)) {
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(tr(language, 'Incorrect PIN'))),
        );
        return;
      }
    }

    if (!context.mounted) return;
    final next = await _askPin(
      context,
      language: language,
      title: tr(language, 'Set new caregiver PIN'),
      label: tr(language, 'Choose 6–8 digits'),
    );
    if (next == null || !context.mounted) return;
    final confirmation = await _askPin(
      context,
      language: language,
      title: tr(language, 'Confirm new caregiver PIN'),
      label: tr(language, 'Enter the new PIN again'),
    );
    if (confirmation == null || !context.mounted) return;
    if (next != confirmation) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr(language, 'PINs do not match'))),
      );
      return;
    }
    try {
      await auth.setPin(next);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr(language, 'Caregiver PIN updated'))),
      );
    } on ArgumentError catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error.message?.toString() ?? tr(language, 'Invalid PIN'),
          ),
        ),
      );
    }
  }

  Future<String?> _askPin(
    BuildContext context, {
    required String language,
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
            child: Text(tr(language, 'Cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, controller.text),
            child: Text(tr(language, 'Continue')),
          ),
        ],
      ),
    );
    controller.dispose();
    return result;
  }

  /// Lets the caregiver pin one of the tablet's installed voices, or go back to
  /// automatic selection. The list comes from the platform, so it shows exactly
  /// what this device can speak with.
  Future<void> _chooseVoice(
    BuildContext context,
    WidgetRef ref,
    String language,
  ) async {
    final voices = await SpeechService.instance.voicesFor(language);
    if (!context.mounted) return;
    if (voices.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            tr(
              language,
              'No installed voices found. Download voice data in Android '
              'Settings, then reopen the communicator.',
            ),
          ),
        ),
      );
      return;
    }
    final selected = await showDialog<TtsVoice?>(
      context: context,
      builder: (dialogContext) => SimpleDialog(
        title: Text(tr(language, 'Voice')),
        children: [
          SimpleDialogOption(
            onPressed: () => Navigator.pop(dialogContext),
            child: Row(
              children: [
                Icon(
                  SpeechService.instance.pinnedVoice == null
                      ? Icons.check_circle
                      : Icons.circle_outlined,
                  size: 20,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    tr(language, 'Automatic (best installed offline voice)'),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          for (final voice in voices)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(dialogContext, voice),
              child: Row(
                children: [
                  Icon(
                    SpeechService.instance.pinnedVoice?.name == voice.name
                        ? Icons.check_circle
                        : Icons.circle_outlined,
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      voice.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (voice.isNetwork)
                    Text(
                      tr(language, 'online'),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                ],
              ),
            ),
        ],
      ),
    );

    if (selected == null) {
      // A null result means either "Automatic" was tapped or the dialog was
      // dismissed; Automatic is the safer of the two, and the subtitle shows it.
      await SpeechService.instance.selectVoice(null);
      ref.read(pinnedVoiceProvider.notifier).state = null;
      await AppDatabase.instance.saveSetting('tts_voice_name', '');
      await AppDatabase.instance.saveSetting('tts_voice_locale', '');
    } else {
      await SpeechService.instance.selectVoice(selected);
      ref.read(pinnedVoiceProvider.notifier).state = selected;
      await AppDatabase.instance.saveSetting('tts_voice_name', selected.name);
      await AppDatabase.instance.saveSetting(
        'tts_voice_locale',
        selected.locale,
      );
    }
  }

  /// Level changes are a caregiver decision, so the PIN is required when one is
  /// set: raising the level makes new words reachable, and lowering it hides
  /// words the learner already knows. Neither happens silently.
  Future<void> _changeLevel(
    BuildContext context,
    WidgetRef ref,
    int current,
  ) async {
    final language = ref.read(languageProvider);
    if (!await _confirmCaregiverPin(context, language: language)) return;
    if (!context.mounted) return;
    final selected = await showDialog<int>(
      context: context,
      builder: (dialogContext) => SimpleDialog(
        title: Text(tr(language, 'Vocabulary level')),
        children: [
          for (
            var level = AacMetrics.firstLevel;
            level <= AacMetrics.lastLevel;
            level++
          )
            SimpleDialogOption(
              onPressed: () => Navigator.pop(dialogContext, level),
              child: Row(
                children: [
                  Icon(
                    level == current
                        ? Icons.check_circle
                        : Icons.circle_outlined,
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      trArgs(language, 'Level {n}', {'n': '$level'}),
                    ),
                  ),
                  Text(
                    AacMetrics.forLevel(level).describe(),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
        ],
      ),
    );
    if (selected == null || !context.mounted) return;
    ref.read(vocabLevelProvider.notifier).state = selected;
    await AppDatabase.instance.setVocabLevel(selected);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          trArgs(language, 'Vocabulary level set to {n}', {'n': '$selected'}),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final language = ref.watch(languageProvider);
    final holdDelay = ref.watch(holdDelayProvider);
    final speechRate = ref.watch(speechRateProvider);
    final speechVolume = ref.watch(speechVolumeProvider);
    final speechPitch = ref.watch(speechPitchProvider);
    final pinnedVoice = ref.watch(pinnedVoiceProvider);
    final level = ref.watch(vocabLevelProvider);
    return Scaffold(
      appBar: AppBar(title: Text(tr(language, 'Touch & display settings'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // The board labels are bilingual, but the language was previously
          // only readable from the database, so Spanish could not be selected.
          ListTile(
            leading: const Icon(Icons.translate),
            title: Text(tr(language, 'Language / Idioma')),
            subtitle: Text(
              tr(
                language,
                'Words on the board speak and display in this language.',
              ),
            ),
            trailing: SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'en', label: Text('EN')),
                ButtonSegment(value: 'es', label: Text('ES')),
                ButtonSegment(value: 'pt', label: Text('PT')),
              ],
              selected: {language},
              onSelectionChanged: (selection) {
                final selected = selection.first;
                ref.read(languageProvider.notifier).state = selected;
                unawaited(
                  AppDatabase.instance.saveSetting('language', selected),
                );
              },
            ),
          ),
          const Divider(),
          SwitchListTile(
            secondary: const Icon(Icons.label_outline),
            title: Text(tr(language, 'Show labels under symbols')),
            subtitle: Text(
              tr(
                language,
                'Turn the words off to leave a symbol-only board. A symbol-only '
                'grid fits more vocabulary, but the learner must already know '
                'the symbols.',
              ),
            ),
            value: ref.watch(showLabelsProvider),
            onChanged: (value) {
              ref.read(showLabelsProvider.notifier).state = value;
              unawaited(
                AppDatabase.instance.saveSetting(
                  'show_labels',
                  value ? '1' : '0',
                ),
              );
            },
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.layers_outlined),
            title: Text(tr(language, 'Vocabulary level')),
            subtitle: Text(
              tr(
                language,
                'Each level draws a larger grid. Words above the current level '
                'stay saved but hidden, so raising it never loses vocabulary.',
              ),
            ),
            trailing: Text(
              '$level',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            onTap: () => _changeLevel(context, ref, level),
          ),
          const Divider(),
          SwitchListTile(
            title: Text(tr(language, 'Tap on release')),
            subtitle: Text(
              tr(
                language,
                'Slide across the grid and activate the button under your '
                'finger when you lift.',
              ),
            ),
            value: ref.watch(tapOnReleaseProvider),
            onChanged: (value) {
              ref.read(tapOnReleaseProvider.notifier).state = value;
              unawaited(
                AppDatabase.instance.saveSetting(
                  'tap_on_release',
                  value ? '1' : '0',
                ),
              );
            },
          ),
          const SizedBox(height: 12),
          Text(
            trArgs(
              language,
              'Hold delay / tap debounce: {ms} ms',
              {'ms': '$holdDelay'},
            ),
          ),
          Slider(
            min: 0,
            max: 1000,
            divisions: 20,
            value: holdDelay.toDouble(),
            label: '$holdDelay ms',
            onChanged: (value) {
              final milliseconds = value.round();
              ref.read(holdDelayProvider.notifier).state = milliseconds;
              unawaited(
                AppDatabase.instance.saveSetting(
                  'hold_delay_ms',
                  milliseconds.toString(),
                ),
              );
            },
          ),
          Text(
            tr(
              language,
              'After a button activates, repeated contacts inside this '
              'interval are ignored. Set to 0 ms to turn debounce off.',
            ),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.record_voice_over_outlined),
            title: Text(
              trArgs(language, 'Voice speed: {percent}%', {
                'percent': '${(speechRate * 100).round()}',
              }),
            ),
            subtitle: Text(
              tr(
                language,
                'Slower speech is easier to follow for many children.',
              ),
            ),
          ),
          Slider(
            min: 0.2,
            max: 0.8,
            divisions: 12,
            value: speechRate,
            label: '${(speechRate * 100).round()}%',
            onChanged: (value) {
              final rounded = (value * 100).round() / 100;
              ref.read(speechRateProvider.notifier).state = rounded;
              unawaited(SpeechService.instance.setRate(rounded));
            },
            onChangeEnd: (value) {
              final rounded = (value * 100).round() / 100;
              unawaited(
                AppDatabase.instance.saveSetting(
                  'speech_rate',
                  rounded.toStringAsFixed(2),
                ),
              );
            },
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.volume_up_outlined),
            title: Text(
              trArgs(language, 'Voice volume: {percent}%', {
                'percent': '${(speechVolume * 100).round()}',
              }),
            ),
            subtitle: Text(
              tr(
                language,
                'How loud the voice is on this tablet. Android media volume '
                'still applies on top of this.',
              ),
            ),
          ),
          Slider(
            min: 0.2,
            max: 1,
            divisions: 16,
            value: speechVolume,
            label: '${(speechVolume * 100).round()}%',
            onChanged: (value) {
              final rounded = (value * 100).round() / 100;
              ref.read(speechVolumeProvider.notifier).state = rounded;
              unawaited(SpeechService.instance.setVolume(rounded));
            },
            onChangeEnd: (value) {
              final rounded = (value * 100).round() / 100;
              unawaited(
                AppDatabase.instance.saveSetting(
                  'speech_volume',
                  rounded.toStringAsFixed(2),
                ),
              );
            },
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.record_voice_over_outlined),
            title: Text(tr(language, 'Voice')),
            subtitle: Text(
              pinnedVoice == null
                  ? tr(language, 'Automatic (best installed offline voice)')
                  : pinnedVoice.label,
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _chooseVoice(context, ref, language),
          ),
          ListTile(
            leading: const Icon(Icons.graphic_eq),
            title: Text(
              trArgs(language, 'Voice pitch: {percent}%', {
                'percent': '${(speechPitch * 100).round()}',
              }),
            ),
            subtitle: Text(
              tr(
                language,
                'Lower is deeper, higher is lighter. Useful when the voice '
                'should sound closer to the person using the board.',
              ),
            ),
          ),
          Slider(
            min: 0.6,
            max: 1.6,
            divisions: 20,
            value: speechPitch,
            label: '${(speechPitch * 100).round()}%',
            onChanged: (value) {
              final rounded = (value * 100).round() / 100;
              ref.read(speechPitchProvider.notifier).state = rounded;
              unawaited(SpeechService.instance.setPitch(rounded));
            },
            onChangeEnd: (value) {
              final rounded = (value * 100).round() / 100;
              unawaited(
                AppDatabase.instance.saveSetting(
                  'speech_pitch',
                  rounded.toStringAsFixed(2),
                ),
              );
            },
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton.icon(
              onPressed: () async {
                try {
                  await SpeechService.instance.speakTest(language);
                } catch (error) {
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        trArgs(language, 'Voice test failed: {error}', {
                          'error': '$error',
                        }),
                      ),
                    ),
                  );
                }
              },
              icon: const Icon(Icons.play_arrow),
              label: Text(tr(language, 'Test voice')),
            ),
          ),
          const SizedBox(height: 20),
          ListTile(
            leading: const Icon(Icons.edit_outlined),
            title: Text(tr(language, 'Edit mode')),
            subtitle: Text(
              tr(
                language,
                'Hold any word for 3 seconds, then enter the caregiver PIN. '
                'In edit mode, tap a word to change it or an empty slot to add '
                'one.',
              ),
            ),
          ),
          const SizedBox(height: 20),
          ListTile(
            leading: const Icon(Icons.lock_outline),
            title: Text(tr(language, 'Caregiver PIN')),
            subtitle: Text(
              tr(language, 'Set or change the PIN used to protect board editing.'),
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _changeCaregiverPin(context, ref),
          ),
          const SizedBox(height: 12),
          ListTile(
            leading: const Icon(Icons.restart_alt),
            title: Text(tr(language, 'Restore starter boards')),
            subtitle: Text(
              tr(
                language,
                'Replace the boards on this tablet with the bundled 7x8 core '
                'vocabulary. Caregiver-made buttons are removed; exported '
                'backups can restore them.',
              ),
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _restoreStarterBoards(context, ref),
          ),
          const SizedBox(height: 12),
          ListTile(
            leading: const Icon(Icons.offline_bolt),
            title: Text(tr(language, 'Offline operation')),
            subtitle: Text(
              tr(
                language,
                'Boards, button text, custom photos and these preferences stay '
                'on this tablet. Download Android English, Spanish and '
                'Portuguese offline speech voices before disconnecting.',
              ),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.image_outlined),
            title: Text(tr(language, 'Pictograms')),
            subtitle: Text(
              tr(
                language,
                'Symbols by ARASAAC (Gobierno de Aragon), CC BY-NC-SA 4.0. '
                'They are bundled in the app and never downloaded at runtime.',
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// True when the caregiver proved identity. Restoring starter boards erases
  /// every custom board, so a child tapping through Settings must not reach it.
  Future<bool> _confirmCaregiverPin(
    BuildContext context, {
    required String language,
  }) async {
    final auth = CaregiverAuthService.instance;
    if (!await auth.hasPin()) return true;
    final remaining = await auth.lockoutRemaining();
    if (!context.mounted) return false;
    if (remaining != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            trArgs(
              language,
              'Settings are locked. Try again in {n} seconds.',
              {'n': '${remaining.inSeconds + 1}'},
            ),
          ),
        ),
      );
      return false;
    }
    final pin = await _askPin(
      context,
      language: language,
      title: tr(language, 'Caregiver PIN required'),
      label: tr(language, 'Enter your PIN to replace all boards'),
    );
    if (pin == null || !context.mounted) return false;
    final valid = await auth.verifyPin(pin);
    if (!context.mounted) return false;
    if (!valid) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr(language, 'Incorrect PIN'))),
      );
    }
    return valid;
  }

  Future<void> _restoreStarterBoards(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final language = ref.read(languageProvider);
    if (!await _confirmCaregiverPin(context, language: language)) return;
    if (!context.mounted) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(tr(language, 'Replace all boards?')),
        content: Text(
          tr(
            language,
            'Every board and button on this tablet will be replaced by the '
            'starter vocabulary. This cannot be undone unless you exported a '
            'backup.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(tr(language, 'Cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(tr(language, 'Restore starter boards')),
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
      SnackBar(content: Text(tr(language, 'Starter boards restored'))),
    );
  }
}
