import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// The app's own family (see pubspec.yaml). Bangla, English, both kinds of
/// digits and the taka sign are all drawn by the same hand.
const appFont = 'AnekBangla';

/// Lists the font's licence with the other open-source licences.
void registerFontLicense() {
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks(const [
      'Anek Bangla',
    ], await rootBundle.loadString('assets/fonts/AnekBangla-OFL.txt'));
  });
}
