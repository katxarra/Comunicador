import 'package:flutter/services.dart';

/// Thin offline bridge to Android Lock Task / Device Owner APIs.
class KioskModeService {
  KioskModeService._();

  static const _channel = MethodChannel('offline_aac/kiosk');
  static final instance = KioskModeService._();

  Future<bool> isDeviceOwner() async =>
      await _channel.invokeMethod<bool>('isDeviceOwner') ?? false;

  Future<bool> isLockTaskActive() async =>
      await _channel.invokeMethod<bool>('isLockTaskActive') ?? false;

  Future<void> enable() async {
    await _channel.invokeMethod<bool>('enable');
  }

  Future<void> disable() async {
    await _channel.invokeMethod<bool>('disable');
  }
}
