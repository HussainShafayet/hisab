import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hishab/core/theme/app_theme.dart';

void main() {
  // Android draws the first moment by itself; another color there flashes.
  for (final (folder, theme) in [
    ('values', AppTheme.light()),
    ('values-night', AppTheme.dark()),
  ]) {
    test('the app opens on the color of its page ($folder)', () {
      final xml = File('android/app/src/main/res/$folder/colors.xml')
          .readAsStringSync();
      final hex = RegExp(r'name="page">#([0-9A-F]{6})<').firstMatch(xml)![1]!;
      expect(theme.colorScheme.surface, Color(int.parse('FF$hex', radix: 16)));
    });
  }
}
