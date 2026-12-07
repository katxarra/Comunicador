import 'package:flutter_test/flutter_test.dart';
import 'package:offline_aac/features/caregiver/services/caregiver_auth_service.dart';

void main() {
  group('CaregiverAuthService PIN policy', () {
    test('rejects PINs shorter than six digits', () {
      expect(
        CaregiverAuthService.instance.setPin('12345'),
        throwsArgumentError,
      );
    });

    test('rejects PINs longer than eight digits', () {
      expect(
        CaregiverAuthService.instance.setPin('123456789'),
        throwsArgumentError,
      );
    });

    test('rejects non-numeric PINs', () {
      expect(
        CaregiverAuthService.instance.setPin('12a456'),
        throwsArgumentError,
      );
    });
  });
}
