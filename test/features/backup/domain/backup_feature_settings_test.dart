import 'package:flutter_test/flutter_test.dart';
import 'package:hishab/features/backup/domain/backup_settings.dart';
import 'package:hishab/features/settings/domain/app_preferences.dart';

void main() {
  group('the mode and the features chosen by hand', () {
    test('are the person\'s choices, so they go into a backup', () {
      expect(isDeviceSetting(PreferenceKeys.featureMode), isFalse);
      expect(isDeviceSetting(PreferenceKeys.featureOverrides), isFalse);
    });
  });
}
