import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hishab/core/app_info.dart';
import 'package:hishab/features/settings/domain/privacy_policy.dart';

import '../../../helpers/pump_app.dart';

String _plain(String text) => text.replaceAll(RegExp(r'\s+'), ' ');

void main() {
  test('the web page says the same as the app', () {
    final page = _plain(
      File('docs/play-store/privacy-policy.md').readAsStringSync(),
    );

    for (final section in privacyPolicy()) {
      expect(page, contains(section.title));
      for (final paragraph in section.paragraphs) {
        expect(page, contains(_plain(paragraph)));
      }
    }
    expect(page, contains(supportEmail));
  });

  testWithDatabase('opens from Settings, with the contact address', (
    tester,
    db,
  ) async {
    useTallScreen(tester);
    await pumpAppWithDatabase(tester, db);
    await openFromMore(tester, 'Settings');
    await openSettingsPage(tester, 'about');

    // The list builds only the rows near the screen, so scroll down to About.
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('feedback')),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text(supportEmail), findsOneWidget);
    await tester.ensureVisible(find.byKey(const ValueKey('privacy-policy')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('privacy-policy')));
    await tester.pumpAndSettle();

    expect(find.text('In short'), findsOneWidget);
    expect(find.text('What stays on your phone'), findsOneWidget);
  });
}
