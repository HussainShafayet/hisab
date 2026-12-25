import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hishab/core/theme/tokens.dart';

/// Drawings have colors and curves of their own.
const _drawings = {'takka.dart', 'confetti.dart', 'category_mark.dart'};

/// Lines of the app, outside the theme files, where [pattern] matches and
/// [allowed] does not accept the match.
List<String> _uses(RegExp pattern, {bool Function(RegExpMatch)? allowed}) {
  final uses = <String>[];
  for (final file in Directory('lib').listSync(recursive: true)) {
    if (file is! File || !file.path.endsWith('.dart')) continue;
    if (file.path.startsWith('lib/core/theme/')) continue;
    final lines = file.readAsLinesSync();
    for (var i = 0; i < lines.length; i++) {
      for (final match in pattern.allMatches(lines[i])) {
        if (allowed?.call(match) ?? false) continue;
        uses.add('${file.path}:${i + 1} ${match[0]}');
      }
    }
  }
  return uses;
}

void main() {
  test('corners come from Corners', () {
    final uses = _uses(RegExp(r'Radius\.circular\([0-9.]+\)'))
      ..removeWhere((use) => _drawings.any(use.contains));
    expect(uses, isEmpty);
  });

  test('colors come from the theme or Palette', () {
    final uses = _uses(RegExp(r'\bColor\(0x\w+\)'))
      ..removeWhere((use) => _drawings.any(use.contains));
    expect(uses, isEmpty);
  });

  test('gaps are on the scale', () {
    expect(
      _uses(
        RegExp(r'SizedBox\((?:height|width): ([0-9.]+)\)'),
        allowed: (match) => gapScale.contains(double.parse(match[1]!)),
      ),
      isEmpty,
    );
  });

  test('durations come from Motion', () {
    final uses = _uses(RegExp(r'Duration\(milliseconds: [0-9]+\)'))
      ..removeWhere((use) => _drawings.any(use.contains))
      // Not an animation: how long to wait for a photo the camera app hands
      // over late.
      ..removeWhere((use) => use.contains('data/receipt_picker.dart'));
    expect(uses, isEmpty);
  });
}
