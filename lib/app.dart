import 'package:flutter/material.dart';

import 'core/theme/aac_theme.dart';
import 'features/communication/presentation/communication_screen.dart';

class AacApp extends StatelessWidget {
  const AacApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Comunicador',
    debugShowCheckedModeBanner: false,
    theme: buildAacTheme(),
    home: const CommunicationScreen(),
  );
}
