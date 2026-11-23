import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';

import '../../../core/database/app_database.dart';

/// Local caregiver authentication. No network service or cloud account is used.
class CaregiverAuthService {
  CaregiverAuthService._();

  static final instance = CaregiverAuthService._();

  static const _saltKey = 'caregiver_pin_salt';
  static const _hashKey = 'caregiver_pin_hash';
  static const _attemptsKey = 'caregiver_pin_failed_attempts';
  static const _lockoutKey = 'caregiver_pin_lockout_until';
  static const _maxAttempts = 5;
  static const _lockoutDuration = Duration(minutes: 1);

  static final _pbkdf2 = Pbkdf2(
    macAlgorithm: Hmac.sha256(),
    iterations: 120000,
    bits: 256,
  );

  Future<bool> hasPin() async {
    final values = await AppDatabase.instance.settings();
    return values[_saltKey] != null && values[_hashKey] != null;
  }

  Future<void> setPin(String pin) async {
    if (!RegExp(r'^\d{6,8}$').hasMatch(pin)) {
      throw ArgumentError('PIN must contain 6 to 8 digits');
    }

    final random = Random.secure();
    final salt = Uint8List.fromList(
      List<int>.generate(16, (_) => random.nextInt(256)),
    );
    final hash = await _derive(pin, salt);

    await AppDatabase.instance.saveSetting(_saltKey, base64UrlEncode(salt));
    await AppDatabase.instance.saveSetting(_hashKey, base64UrlEncode(hash));
    await _clearFailures();
  }

  Future<bool> verifyPin(String pin) async {
    if (await lockoutRemaining() != null) return false;

    final values = await AppDatabase.instance.settings();
    final encodedSalt = values[_saltKey];
    final encodedHash = values[_hashKey];
    if (encodedSalt == null || encodedHash == null) return false;

    final salt = base64Url.decode(encodedSalt);
    final expected = base64Url.decode(encodedHash);
    final actual = await _derive(pin, salt);
    if (_constantTimeEquals(actual, expected)) {
      await _clearFailures();
      return true;
    }

    final attempts = (int.tryParse(values[_attemptsKey] ?? '0') ?? 0) + 1;
    if (attempts >= _maxAttempts) {
      final until = DateTime.now().add(_lockoutDuration).millisecondsSinceEpoch;
      await AppDatabase.instance.saveSetting(_attemptsKey, '0');
      await AppDatabase.instance.saveSetting(_lockoutKey, until.toString());
    } else {
      await AppDatabase.instance.saveSetting(_attemptsKey, attempts.toString());
    }
    return false;
  }

  Future<Duration?> lockoutRemaining() async {
    final values = await AppDatabase.instance.settings();
    final until = int.tryParse(values[_lockoutKey] ?? '');
    if (until == null) return null;

    final remaining = DateTime.fromMillisecondsSinceEpoch(until).difference(DateTime.now());
    if (remaining <= Duration.zero) {
      await AppDatabase.instance.saveSetting(_lockoutKey, '0');
      return null;
    }
    return remaining;
  }

  Future<void> _clearFailures() async {
    await AppDatabase.instance.saveSetting(_attemptsKey, '0');
    await AppDatabase.instance.saveSetting(_lockoutKey, '0');
  }

  Future<List<int>> _derive(String pin, List<int> salt) async {
    final key = await _pbkdf2.deriveKey(
      secretKey: SecretKey(utf8.encode(pin)),
      nonce: salt,
    );
    return key.extractBytes();
  }

  bool _constantTimeEquals(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    var difference = 0;
    for (var i = 0; i < a.length; i++) {
      difference |= a[i] ^ b[i];
    }
    return difference == 0;
  }
}
).hasMatch(pin)) {
      throw ArgumentError('PIN must contain 6 to 8 digits');
    }

    final random = Random.secure();
    final salt = Uint8List.fromList(
      List<int>.generate(16, (_) => random.nextInt(256)),
    );
    final hash = await _derive(pin, salt);

    await AppDatabase.instance.saveSetting(_saltKey, base64UrlEncode(salt));
    await AppDatabase.instance.saveSetting(_hashKey, base64UrlEncode(hash));
    await _clearFailures();
  }

  Future<bool> verifyPin(String pin) async {
    if (await lockoutRemaining() != null) return false;

    final values = await AppDatabase.instance.settings();
    final encodedSalt = values[_saltKey];
    final encodedHash = values[_hashKey];
    if (encodedSalt == null || encodedHash == null) return false;

    final salt = base64Url.decode(encodedSalt);
    final expected = base64Url.decode(encodedHash);
    final actual = await _derive(pin, salt);
    if (_constantTimeEquals(actual, expected)) {
      await _clearFailures();
      return true;
    }

    final attempts = (int.tryParse(values[_attemptsKey] ?? '0') ?? 0) + 1;
    if (attempts >= _maxAttempts) {
      final until = DateTime.now().add(_lockoutDuration).millisecondsSinceEpoch;
      await AppDatabase.instance.saveSetting(_attemptsKey, '0');
      await AppDatabase.instance.saveSetting(_lockoutKey, until.toString());
    } else {
      await AppDatabase.instance.saveSetting(_attemptsKey, attempts.toString());
    }
    return false;
  }

  Future<Duration?> lockoutRemaining() async {
    final values = await AppDatabase.instance.settings();
    final until = int.tryParse(values[_lockoutKey] ?? '');
    if (until == null) return null;

    final remaining = DateTime.fromMillisecondsSinceEpoch(until).difference(DateTime.now());
    if (remaining <= Duration.zero) {
      await AppDatabase.instance.saveSetting(_lockoutKey, '0');
      return null;
    }
    return remaining;
  }

  Future<void> _clearFailures() async {
    await AppDatabase.instance.saveSetting(_attemptsKey, '0');
    await AppDatabase.instance.saveSetting(_lockoutKey, '0');
  }

  Future<List<int>> _derive(String pin, List<int> salt) async {
    final key = await _pbkdf2.deriveKey(
      secretKey: SecretKey(utf8.encode(pin)),
      nonce: salt,
    );
    return key.extractBytes();
  }

  bool _constantTimeEquals(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    var difference = 0;
    for (var i = 0; i < a.length; i++) {
      difference |= a[i] ^ b[i];
    }
    return difference == 0;
  }
}
