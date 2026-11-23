import 'package:flutter/material.dart';
import 'features/communication/presentation/communication_screen.dart';

class AacApp extends StatelessWidget {
  const AacApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Offline AAC',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF315C68)),
      scaffoldBackgroundColor: const Color(0xFFF4F6F7),
    ),
    home: const CommunicationScreen(),
  );
}
