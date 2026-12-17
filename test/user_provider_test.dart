import 'package:flutter_test/flutter_test.dart';

import 'package:fraudshield/models/user_profile.dart';
import 'package:fraudshield/providers/user_provider.dart';
import 'package:fraudshield/utils/validators.dart';

void main() {
  group('UserProfile and mobile validator', () {
    test('validateMobile accepts valid numbers and rejects invalid inputs', () {
      expect(validateMobile(''), isNotNull);
      expect(validateMobile('12345'), isNotNull);
      expect(validateMobile('abc9876543'), isNotNull);
      expect(validateMobile('+91 9876543210'), isNull);
      expect(validateMobile('9876543210'), isNull);
    });

    test('UserProfile.initials computes 1 or 2 uppercase letters', () {
      const UserProfile twoNames = UserProfile(
        name: 'Aarav Sharma',
        email: 'a@b.com',
        mobile: '9876543210',
        highRiskAlerts: true,
        mediumRiskAlerts: true,
        weeklySummary: false,
      );
      expect(twoNames.initials, 'AS');
      expect(twoNames.copyWith(name: 'Priya').initials, 'P');
      expect(twoNames.copyWith(name: '  ').initials, 'U');
    });
  });

  group('UserProvider', () {
    test('loads default demo profile and updates name and mobile', () {
      final UserProvider provider = UserProvider();
      int notifications = 0;
      provider.addListener(() => notifications++);

      expect(provider.profile.name, 'Aarav Sharma');
      expect(provider.profile.initials, 'AS');

      provider.updateProfile(name: 'Priya Nair', mobile: '+91 9123456789');
      expect(provider.profile.name, 'Priya Nair');
      expect(provider.profile.initials, 'PN');
      expect(provider.profile.mobile, '+91 9123456789');
      expect(notifications, 1);

      // Same values should not trigger duplicate notification.
      provider.updateProfile(name: 'Priya Nair', mobile: '+91 9123456789');
      expect(notifications, 1);
    });

    test('toggles notification preferences and resets cleanly', () {
      final UserProvider provider = UserProvider();
      int notifications = 0;
      provider.addListener(() => notifications++);

      provider.setHighRiskAlerts(false);
      provider.setMediumRiskAlerts(false);
      provider.setWeeklySummary(true);

      expect(provider.profile.highRiskAlerts, isFalse);
      expect(provider.profile.mediumRiskAlerts, isFalse);
      expect(provider.profile.weeklySummary, isTrue);
      expect(notifications, 3);

      provider.updateProfile(name: 'Test User', mobile: '9999999999');
      provider.reset();

      expect(provider.profile.name, 'Aarav Sharma');
      expect(provider.profile.highRiskAlerts, isTrue);
      expect(provider.profile.mediumRiskAlerts, isTrue);
      expect(provider.profile.weeklySummary, isFalse);
    });
  });
}
