import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'app.dart';
import 'core/database/app_database.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Light status-bar icons on the board's own chrome. Immersive full screen was
  // tried and reverted: Android shows a one-time "Viewing full screen — swipe
  // down to exit" modal on first launch, which is a worse first impression than
  // a status bar and is confusing on a child's device.
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      systemNavigationBarColor: Color(0xFFEDEDEA),
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
  );
  await AppDatabase.instance.database;
  runApp(const ProviderScope(child: AacApp()));
}
