import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'database/app_database.dart';
import 'models/aac_board.dart';
import 'models/aac_button.dart';
import 'services/tts_service.dart';

final databaseProvider = Provider<AppDatabase>((ref) => throw UnimplementedError());
final ttsProvider = Provider<TtsService>((ref) => TtsService());
final currentBoardProvider = StateProvider<AacBoard?>((ref) => null);
final languageProvider = StateProvider<bool>((ref) => false);
final speechSequenceProvider = StateProvider<List<AacButton>>((ref) => []);
final speakingIndexProvider = StateProvider<int?>((ref) => null);
final appSettingsProvider = StateProvider<AppSettings>((ref) => const AppSettings());

class AppSettings {
  const AppSettings({this.adultMode=false,this.tapOnRelease=false,this.holdDelayMs=0});
  final bool adultMode, tapOnRelease;
  final int holdDelayMs;
  AppSettings copyWith({bool? adultMode,bool? tapOnRelease,int? holdDelayMs}) => AppSettings(
    adultMode:adultMode??this.adultMode,tapOnRelease:tapOnRelease??this.tapOnRelease,
    holdDelayMs:holdDelayMs??this.holdDelayMs);
}

final boardButtonsProvider = FutureProvider.family<List<AacButton>, int>((ref,id) async {
  return ref.watch(databaseProvider).buttons(id);
});
