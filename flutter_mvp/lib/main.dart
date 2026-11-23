import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/database/app_database.dart';
import 'core/providers.dart';
import 'core/theme/app_theme.dart';
import 'features/communication/communication_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final database = AppDatabase();
  await database.database;
  runApp(ProviderScope(
    overrides: [databaseProvider.overrideWithValue(database)],
    child: const ZiovoApp(),
  ));
}

class ZiovoApp extends ConsumerWidget {
  const ZiovoApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dark = ref.watch(appSettingsProvider).adultMode;
    return MaterialApp(
      title: 'Ziovo AAC',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.kids,
      darkTheme: AppTheme.adult,
      themeMode: dark ? ThemeMode.dark : ThemeMode.light,
      home: const CommunicationScreen(),
    );
  }
}
