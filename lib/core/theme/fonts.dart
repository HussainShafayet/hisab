import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// The family Bangla letters and the taka sign are drawn with (see
/// pubspec.yaml). The main font has none of them.
const banglaFont = 'NotoSansBengali';

/// Lists the font's licence with the other open-source licences.
void registerFontLicense() {
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks(const [
      'Noto Sans Bengali',
    ], await rootBundle.loadString('assets/fonts/NotoSansBengali-OFL.txt'));
  });
}
