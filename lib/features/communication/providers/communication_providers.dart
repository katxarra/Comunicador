import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/app_database.dart';
import '../../../core/models/aac_board.dart';
import '../../../core/models/aac_button.dart';
import '../../../core/theme/aac_metrics.dart';
import '../services/speech_service.dart';
final boardsProvider = FutureProvider<List<AacBoard>>((ref) => AppDatabase.instance.boards());
final buttonsProvider = FutureProvider.family<List<AacButton>, int>((ref, id) => AppDatabase.instance.buttons(id));
final languageProvider = StateProvider<String>((ref) => 'en');
final editModeProvider = StateProvider<bool>((ref) => false);
final tapOnReleaseProvider = StateProvider<bool>((ref) => false);
final holdDelayProvider = StateProvider<int>((ref) => 0);
final speechRateProvider = StateProvider<double>((ref) => 0.45);

/// Voice output volume, 0.2 to 1.0. Persisted as `speech_volume`.
final speechVolumeProvider = StateProvider<double>((ref) => 1.0);

/// Voice pitch, 0.6 to 1.6. Persisted as `speech_pitch`.
final speechPitchProvider = StateProvider<double>((ref) => 1.0);

/// Voice the caregiver pinned, or null for automatic selection.
final pinnedVoiceProvider = StateProvider<TtsVoice?>((ref) => null);

/// Whether tiles print their word under the symbol.
///
/// Symbol-only boards are the densest layout and the closest to the reference
/// app; caregivers turn the labels back on when a learner is still learning to
/// read the symbols.
final showLabelsProvider = StateProvider<bool>((ref) => true);

/// Vocabulary level shared by every board.
///
/// Starts at the highest level so the first frame never hides words that the
/// stored preference may allow; [CommunicationScreen] replaces it with the value
/// from `app_settings` as soon as the database answers.
final vocabLevelProvider = StateProvider<int>(
  (ref) => AacMetrics.lastLevel,
);
