import 'package:flutter/material.dart';

import 'core/theme/fitzgerald_colors.dart';
import 'features/communication/presentation/communication_screen.dart';

class AacApp extends StatelessWidget {
  const AacApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Comunicador',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFF4A90D9),
        surface: Colors.white,
      ),
      scaffoldBackgroundColor: AacPalette.page,
    ),
    home: const CommunicationScreen(),
  );
}
