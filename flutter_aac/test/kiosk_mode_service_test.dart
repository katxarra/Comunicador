import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offline_aac/features/settings/services/kiosk_mode_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('offline_aac/kiosk');

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  group('KioskModeService', () {
    test('reads Device Owner and Lock Task status from Android', () async {
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(channel, (call) async {
        return switch (call.method) {
          'isDeviceOwner' => true,
          'isLockTaskActive' => false,
          _ => null,
        };
      });

      expect(await KioskModeService.instance.isDeviceOwner(), isTrue);
      expect(await KioskModeService.instance.isLockTaskActive(), isFalse);
    });

    test('forwards enable and disable commands', () async {
      final calls = <String>[];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
        calls.add(call.method);
        return true;
      });

      await KioskModeService.instance.enable();
      await KioskModeService.instance.disable();

      expect(calls, ['enable', 'disable']);
    });
  });
}
