import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hishab/core/theme/app_theme.dart';
import 'package:hishab/core/theme/fonts.dart';

void main() {
  test('both themes fall back to the Bangla font', () {
    for (final theme in [AppTheme.light(), AppTheme.dark()]) {
      expect(theme.textTheme.bodyMedium?.fontFamilyFallback, [banglaFont]);
      expect(theme.textTheme.headlineMedium?.fontFamilyFallback, [banglaFont]);
    }
  });

  test('every font file named in pubspec.yaml is there, with its licence', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final named = RegExp(r'assets/fonts/\S+')
        .allMatches(pubspec)
        .map((match) => match[0]!)
        .toList();

    expect(named, hasLength(5));
    for (final path in named) {
      expect(File(path).existsSync(), isTrue, reason: path);
    }
    expect(pubspec, contains('family: $banglaFont'));
  });
}
